//

import EventKit
import Foundation

/// EventKit으로 내보낼 수 있는 앱.
enum EventKitTarget: CaseIterable, Identifiable {
    case calendar
    case reminders

    var id: Self { self }

    var title: String {
        switch self {
        case .calendar: "캘린더"
        case .reminders: "미리 알림"
        }
    }

    var systemImage: String {
        switch self {
        case .calendar: "calendar"
        case .reminders: "checklist"
        }
    }

    var entityType: EKEntityType {
        switch self {
        case .calendar: .event
        case .reminders: .reminder
        }
    }
}

/// 기록을 다른 앱의 항목으로 만들거나 갱신한다.
///
/// EventKit 식별자는 기기마다 다르거나 동기화 뒤에 바뀔 수 있다. 그래서 항목의 메모 끝에 기록의 `id`를 남겨
/// 어느 기기에서 다시 내보내도 같은 항목을 찾는다.
struct EventKitExporter {
    struct Result: Equatable {
        var createdCount = 0
        var updatedCount = 0
    }

    struct CalendarNotFoundError: LocalizedError {
        var errorDescription: String? { "고른 캘린더나 목록을 찾을 수 없습니다. 다시 고르세요." }
    }

    let target: EventKitTarget
    let store = EKEventStore()

    /// 처음 부를 때만 시스템이 권한을 묻는다. 이미 거부했으면 묻지 않고 `false`를 돌려준다.
    func requestAccess() async throws -> Bool {
        switch target {
        case .calendar: try await store.requestFullAccessToEvents()
        case .reminders: try await store.requestFullAccessToReminders()
        }
    }

    /// 항목을 저장할 수 있는 캘린더나 목록.
    var calendars: [EKCalendar] {
        store.calendars(for: target.entityType).filter(\.allowsContentModifications)
    }

    var defaultCalendar: EKCalendar? {
        switch target {
        case .calendar: store.defaultCalendarForNewEvents
        case .reminders: store.defaultCalendarForNewReminders()
        }
    }

    /// `EKCalendar`는 만든 `EKEventStore`에서만 쓸 수 있으므로 식별자로 받는다.
    func export(_ logs: [WorkoutLog], toCalendar identifier: String) async throws -> Result {
        guard let calendar = store.calendar(withIdentifier: identifier) else { throw CalendarNotFoundError() }
        var result = Result()
        let existing: [UUID: EKCalendarItem] = switch target {
        case .calendar: exportedEvents(around: logs.map(\.date))
        case .reminders: await exportedReminders()
        }
        do {
            for log in logs {
                var item = existing[log.id]
                // 계정이 다른 캘린더나 목록으로는 옮길 수 없으므로 지우고 새로 만든다.
                if let old = item, old.calendar.source != calendar.source {
                    try remove(old)
                    item = nil
                }
                if item == nil {
                    result.createdCount += 1
                } else {
                    result.updatedCount += 1
                }
                switch target {
                case .calendar: try save(log, as: item as? EKEvent ?? EKEvent(eventStore: store), in: calendar)
                case .reminders: try save(log, as: item as? EKReminder ?? EKReminder(eventStore: store), in: calendar)
                }
            }
            try store.commit()
        } catch {
            store.reset()
            throw error
        }
        return result
    }

    private func save(_ log: WorkoutLog, as event: EKEvent, in calendar: EKCalendar) throws {
        setCommonValues(of: event, log, calendar)
        event.isAllDay = true
        event.startDate = log.date
        event.endDate = log.date
        try store.save(event, span: .thisEvent, commit: false)
    }

    private func save(_ log: WorkoutLog, as reminder: EKReminder, in calendar: EKCalendar) throws {
        setCommonValues(of: reminder, log, calendar)
        // 시각을 넣지 않아야 종일 마감으로 표시된다.
        reminder.dueDateComponents = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: log.date)
        let isCompleted = log.status != .planned
        if reminder.isCompleted != isCompleted {
            reminder.isCompleted = isCompleted
        }
        try store.save(reminder, commit: false)
    }

    private func setCommonValues(of item: EKCalendarItem, _ log: WorkoutLog, _ calendar: EKCalendar) {
        item.calendar = calendar
        item.title = log.exportTitle
        item.notes = Self.notes(for: log)
    }

    private func remove(_ item: EKCalendarItem) throws {
        if let event = item as? EKEvent {
            try store.remove(event, span: .thisEvent, commit: false)
        } else if let reminder = item as? EKReminder {
            try store.remove(reminder, commit: false)
        }
    }

    /// 앱이 내보낸 일정. 운동일을 바꾼 뒤 다시 내보낸 경우도 찾도록 앞뒤 1년을 함께 찾는다.
    private func exportedEvents(around dates: [Date]) -> [UUID: EKEvent] {
        let year: TimeInterval = 365 * 86400
        guard var start = dates.min()?.addingTimeInterval(-year), let end = dates.max()?.addingTimeInterval(year) else { return [:] }
        var events: [UUID: EKEvent] = [:]
        // EventKit은 한 번에 4년까지만 찾으므로 나눠서 찾는다.
        while start < end {
            let next = min(start.addingTimeInterval(3 * year), end)
            for event in store.events(matching: store.predicateForEvents(withStart: start, end: next, calendars: nil)) {
                if let id = Self.logID(inNotes: event.notes) {
                    events[id] = event
                }
            }
            start = next
        }
        return events
    }

    /// 앱이 내보낸 미리 알림. 완료한 항목도 함께 찾는다.
    private func exportedReminders() async -> [UUID: EKReminder] {
        await withCheckedContinuation { continuation in
            store.fetchReminders(matching: store.predicateForReminders(in: nil)) { reminders in
                var found: [UUID: EKReminder] = [:]
                for reminder in reminders ?? [] {
                    if let id = Self.logID(inNotes: reminder.notes) {
                        found[id] = reminder
                    }
                }
                continuation.resume(returning: found)
            }
        }
    }

    private static let marker = "Sminata ID: "

    static func notes(for log: WorkoutLog) -> String {
        "\(log.exportNotes)\n\n\(marker)\(log.id.uuidString)"
    }

    /// 메모에 남긴 기록의 `id`. 앱이 내보낸 항목이 아니면 `nil`이다.
    static func logID(inNotes notes: String?) -> UUID? {
        guard let notes, let range = notes.range(of: marker, options: .backwards) else { return nil }
        return UUID(uuidString: String(notes[range.upperBound...].prefix(36)))
    }
}
