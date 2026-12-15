//

import EventKit
import Foundation
import Testing
@testable import sminata

@MainActor
@Suite(.serialized)
struct EventKitExporterTests {

    private func sampleLog() -> WorkoutLog {
        WorkoutLog(
            date: DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!,
            exercise: "백스쿼트", load: "60kg", reps: "5", sets: "5", method: "E2MOM",
            plan: "같은 속도 유지", result: "마지막 세트 4회", status: .failure
        )
    }

    @Test func 제목과_메모를_만들고_빈_항목은_뺀다() {
        let log = sampleLog()
        #expect(log.exportTitle == "백스쿼트 · 60kg · 횟수 5 · 세트 5")
        #expect(log.exportNotes == "운동 방식: E2MOM\n상태: 실패\n계획: 같은 속도 유지\n결과: 마지막 세트 4회")

        let empty = WorkoutLog(date: .now, exercise: "데드리프트")
        #expect(empty.exportTitle == "데드리프트")
        #expect(empty.exportNotes == "상태: 예정")
    }

    @Test func 메모에_남긴_기록의_식별자를_찾는다() {
        let log = sampleLog()
        log.result = "Sminata ID: 직접 적은 글"
        #expect(EventKitExporter.logID(inNotes: EventKitExporter.notes(for: log)) == log.id)
        #expect(EventKitExporter.logID(inNotes: "Sminata ID: 직접 적은 글") == nil)
        #expect(EventKitExporter.logID(inNotes: nil) == nil)
    }

#if targetEnvironment(simulator)
    // 실제 캘린더를 건드리지 않도록 시뮬레이터에서만, 미리 권한을 준 경우에만 실행한다.
    // xcrun simctl privacy booted grant calendar kr.me.seesaw.sminata
    @Test(.enabled(if: EKEventStore.authorizationStatus(for: .event) == .fullAccess))
    func 다시_내보내면_일정을_갱신하고_지운_일정은_새로_만든다() async throws {
        let exporter = EventKitExporter(target: .calendar)
        let calendar = try #require(exporter.defaultCalendar).calendarIdentifier
        let log = sampleLog()
        let store = EKEventStore()

        // 저장한 내용이 다른 EKEventStore에 보이기까지 시간이 조금 걸린다.
        func events(count: Int) async throws -> [EKEvent] {
            for _ in 0..<20 where events().count != count {
                try await Task.sleep(for: .milliseconds(100))
            }
            return events()
        }
        func events() -> [EKEvent] {
            let predicate = store.predicateForEvents(
                withStart: log.date.addingTimeInterval(-40 * 86400), end: log.date.addingTimeInterval(40 * 86400), calendars: nil
            )
            return store.events(matching: predicate).filter { EventKitExporter.logID(inNotes: $0.notes) == log.id }
        }

        #expect(try await exporter.export([log], toCalendar: calendar) == .init(createdCount: 1))
        let created = try await events(count: 1)
        #expect(created.map(\.title) == [log.exportTitle])
        #expect(created.allSatisfy { $0.isAllDay && Calendar.current.isDate($0.startDate, inSameDayAs: log.date) })

        // 운동일을 바꾼 뒤 다른 기기처럼 새로 만든 exporter로 내보내도 같은 일정을 고친다.
        log.date = log.date.addingTimeInterval(30 * 86400)
        log.load = "65kg"
        #expect(try await EventKitExporter(target: .calendar).export([log], toCalendar: calendar) == .init(updatedCount: 1))
        try await Task.sleep(for: .seconds(1))
        let updated = events()
        #expect(updated.map(\.title) == [log.exportTitle])
        #expect(updated.allSatisfy { Calendar.current.isDate($0.startDate, inSameDayAs: log.date) })

        try store.remove(try #require(updated.first), span: .thisEvent)
        #expect(try await events(count: 0).isEmpty)
        #expect(try await EventKitExporter(target: .calendar).export([log], toCalendar: calendar) == .init(createdCount: 1))
        let recreated = try await events(count: 1)
        #expect(recreated.count == 1)
        try store.remove(try #require(recreated.first), span: .thisEvent)
    }

    // xcrun simctl privacy booted grant reminders kr.me.seesaw.sminata
    @Test(.enabled(if: EKEventStore.authorizationStatus(for: .reminder) == .fullAccess))
    func 다시_내보내면_미리_알림을_갱신하고_지운_항목은_새로_만든다() async throws {
        let exporter = EventKitExporter(target: .reminders)
        let calendar = try #require(exporter.defaultCalendar).calendarIdentifier
        let log = sampleLog()
        log.status = .planned
        let store = EKEventStore()

        func reminders() async -> [EKReminder] {
            await withCheckedContinuation { continuation in
                store.fetchReminders(matching: store.predicateForReminders(in: nil)) { reminders in
                    continuation.resume(returning: reminders ?? [])
                }
            }
            .filter { EventKitExporter.logID(inNotes: $0.notes) == log.id }
        }

        #expect(try await exporter.export([log], toCalendar: calendar) == .init(createdCount: 1))
        try await Task.sleep(for: .seconds(1))
        let created = await reminders()
        #expect(created.map(\.title) == [log.exportTitle])
        #expect(created.map(\.isCompleted) == [false])
        let due = try #require(created.first?.dueDateComponents)
        #expect([due.year, due.month, due.day, due.hour, due.minute] == [2026, 1, 5, nil, nil])

        // 완료한 항목도 다시 찾아 고친다.
        log.status = .success
        #expect(try await EventKitExporter(target: .reminders).export([log], toCalendar: calendar) == .init(updatedCount: 1))
        log.load = "65kg"
        #expect(try await EventKitExporter(target: .reminders).export([log], toCalendar: calendar) == .init(updatedCount: 1))
        try await Task.sleep(for: .seconds(1))
        let updated = await reminders()
        #expect(updated.map(\.title) == [log.exportTitle])
        #expect(updated.map(\.isCompleted) == [true])

        try store.remove(try #require(updated.first), commit: true)
        try await Task.sleep(for: .seconds(1))
        #expect(try await EventKitExporter(target: .reminders).export([log], toCalendar: calendar) == .init(createdCount: 1))
        try await Task.sleep(for: .seconds(1))
        let recreated = await reminders()
        #expect(recreated.count == 1)
        try store.remove(try #require(recreated.first), commit: true)
    }
#endif
}
