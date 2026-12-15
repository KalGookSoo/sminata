//

import EventKit

/// EventKit으로 내보낼 수 있는 앱.
enum EventKitTarget: CaseIterable, Identifiable {
    case calendar

    var id: Self { self }

    var title: String {
        switch self {
        case .calendar: "캘린더"
        }
    }

    var systemImage: String {
        switch self {
        case .calendar: "calendar"
        }
    }

    var entityType: EKEntityType {
        switch self {
        case .calendar: .event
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

    let target: EventKitTarget
    let store = EKEventStore()

    /// 처음 부를 때만 시스템이 권한을 묻는다. 이미 거부했으면 묻지 않고 `false`를 돌려준다.
    func requestAccess() async throws -> Bool {
        switch target {
        case .calendar: try await store.requestFullAccessToEvents()
        }
    }

    /// 항목을 저장할 수 있는 캘린더나 목록.
    var calendars: [EKCalendar] {
        store.calendars(for: target.entityType).filter(\.allowsContentModifications)
    }

    var defaultCalendar: EKCalendar? {
        switch target {
        case .calendar: store.defaultCalendarForNewEvents
        }
    }

    func export(_ logs: [WorkoutLog], to calendar: EKCalendar) async throws -> Result {
        var result = Result()
        let existing = exportedEvents(around: logs.map(\.date))
        do {
            for log in logs {
                var event = existing[log.id]
                // 계정이 다른 캘린더로는 옮길 수 없으므로 지우고 새로 만든다.
                if let old = event, old.calendar.source != calendar.source {
                    try store.remove(old, span: .thisEvent, commit: false)
                    event = nil
                }
                if event == nil {
                    result.createdCount += 1
                } else {
                    result.updatedCount += 1
                }
                let item = event ?? EKEvent(eventStore: store)
                item.calendar = calendar
                item.title = log.exportTitle
                item.notes = Self.notes(for: log)
                item.isAllDay = true
                item.startDate = log.date
                item.endDate = log.date
                try store.save(item, span: .thisEvent, commit: false)
            }
            try store.commit()
        } catch {
            store.reset()
            throw error
        }
        return result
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
