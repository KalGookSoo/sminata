//

import Foundation
import Testing
@testable import sminata

@MainActor
struct WidgetSnapshotTests {
    private let day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!
    private func day(after days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: day)! }

    @Test func 오늘_이후의_일정을_날짜별로_당일의_상태와_함께_담는다() throws {
        let snapshot = WidgetSnapshot(logs: [
            WorkoutLog(date: day(after: 1), exercise: "풀업"),
            WorkoutLog(date: day, exercise: "데드리프트", result: "가볍다", createdAt: day.addingTimeInterval(1)),
            WorkoutLog(date: day, exercise: "백스쿼트", load: "60kg", createdAt: day),
            WorkoutLog(date: day(after: -1), exercise: "벤치프레스"),
        ], records: [], today: day)
        let decoded = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(snapshot))
        #expect(decoded == snapshot)
        #expect(decoded.workouts(on: day).map(\.exercise) == ["백스쿼트", "데드리프트"])
        #expect(decoded.workouts(on: day).map(\.progress) == [.planned, .completed])
        #expect(decoded.workouts(on: day(after: 1)).map(\.exercise) == ["풀업"])
        #expect(decoded.workouts(on: day(after: 2)).isEmpty)
        #expect(decoded.workouts.count == 3)
    }

    @Test func 종목별로_달성일이_가장_최근인_1RM을_최근_종목부터_담는다() {
        // 받은 기록은 최신 달성일부터 정렬되어 있다.
        let snapshot = WidgetSnapshot(logs: [], records: [
            OneRepMax(date: day(after: 2), exercise: "데드리프트", load: "140kg"),
            OneRepMax(date: day(after: 1), exercise: "백스쿼트 ", load: "95kg"),
            OneRepMax(date: day, exercise: "백스쿼트", load: "100kg"),
        ])
        #expect(snapshot.records.map(\.exercise) == ["데드리프트", "백스쿼트"])
        #expect(snapshot.records.map(\.load) == ["140kg", "95kg"])
    }

    @Test func 위젯_링크를_주소로_바꿨다가_그대로_읽는다() {
        for link in [WidgetLink.today, .exercise("백스쿼트 & 정지 100%")] {
            #expect(WidgetLink(url: link.url) == link)
        }
        #expect(WidgetLink(url: URL(filePath: "/tmp/plan.sminata")) == nil)
    }
}
