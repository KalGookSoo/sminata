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
        for link in [
            WidgetLink.today, .day(day.storedDay()), .workout(UUID()), .exercise("백스쿼트 & 정지 100%"),
            .addWorkout, .addOneRepMax, .percentage, .unit,
        ] {
            #expect(WidgetLink(url: link.url) == link)
        }
        #expect(WidgetLink(url: URL(filePath: "/tmp/plan.sminata")) == nil)
    }

    @Test func 최신_1RM에_직전_기록에서_바뀐_무게를_담는다() {
        let record = WidgetSnapshot(logs: [], records: [
            OneRepMax(date: day(after: 2), exercise: "백스쿼트", load: "100kg"),
            OneRepMax(date: day(after: 1), exercise: "백스쿼트", load: "무거움"),
            OneRepMax(date: day, exercise: "백스쿼트", load: "92.5kg"),
        ]).records[0]
        #expect(record.points.map(\.value) == [92.5, 100])
        #expect(record.change == 7.5)

        let unreadable = WidgetSnapshot(logs: [], records: [
            OneRepMax(date: day(after: 2), exercise: "백스쿼트", load: "무거움"),
            OneRepMax(date: day(after: 1), exercise: "백스쿼트", load: "100kg"),
            OneRepMax(date: day, exercise: "백스쿼트", load: "90kg"),
        ]).records[0]
        #expect(unreadable.change == nil)
    }

    @Test func 고르지_않으면_오늘_남은_종목의_지난_기록을_최근_것부터_찾는다() {
        var logs = (1...5).map { WorkoutLog(date: day(after: -$0), exercise: "벤치프레스 ", load: "\($0)kg", status: .success) }
        logs += [
            WorkoutLog(date: day(after: -1), exercise: "풀업", load: "0lb", status: .failure),
            WorkoutLog(date: day(after: -2), exercise: "풀업"),
            WorkoutLog(date: day, exercise: "벤치프레스"),
        ]
        let snapshot = WidgetSnapshot(logs: logs, records: [], today: day)
        #expect(snapshot.performances(of: nil, on: day).map(\.load) == ["1kg", "2kg", "3kg"])
        #expect(snapshot.performances(of: "풀업", on: day).map(\.progress) == [.failure])
        #expect(snapshot.performances(of: "풀업", on: day).map(\.load) == [""])
        #expect(snapshot.performances(of: "데드리프트", on: day).isEmpty)
    }

    @Test func 다음_날부터의_일정을_날짜별로_묶는다() {
        let snapshot = WidgetSnapshot(logs: [
            WorkoutLog(date: day, exercise: "백스쿼트"),
            WorkoutLog(date: day(after: 3), exercise: "풀업"),
            WorkoutLog(date: day(after: 1), exercise: "데드리프트"),
        ], records: [], today: day)
        #expect(snapshot.upcoming(after: day).map { $0.workouts.map(\.exercise) } == [["데드리프트"], ["풀업"]])
        #expect(snapshot.upcoming(after: day(after: 1)).map { $0.workouts.map(\.exercise) } == [["풀업"]])
    }

    @Test func 연속_주는_이번_주에_아직_운동하지_않아도_끊기지_않는다() {
        // 2026년 1월 5일은 월요일이다.
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        func streak(_ offsets: [Int]) -> Int {
            WidgetSnapshot(
                logs: offsets.map { WorkoutLog(date: day(after: $0), exercise: "백스쿼트", status: .success) }, records: [], today: day
            ).weekStreak(on: day, calendar: calendar)
        }
        #expect(streak([]) == 0)
        #expect(streak([0]) == 1)
        #expect(streak([-1, -8]) == 2)
        #expect(streak([0, -1, -8, -22]) == 3)
        #expect(streak([-8]) == 0)
        // 앞으로의 날짜에 적은 결과는 세지 않는다.
        #expect(streak([1]) == 0)
    }

    @Test func 날짜별_상태는_결과가_없으면_지난_뒤에_미수행이_된다() {
        let snapshot = WidgetSnapshot(logs: [
            WorkoutLog(date: day, exercise: "백스쿼트"),
            WorkoutLog(date: day, exercise: "풀업", status: .success),
        ], records: [OneRepMax(date: day(after: -1), exercise: "백스쿼트", load: "100kg")], today: day)
        #expect(snapshot.days.map(\.hasRecord) == [true, false])
        #expect(Set(snapshot.days[1].progresses(on: day)) == [.planned, .success])
        #expect(Set(snapshot.days[1].progresses(on: day(after: 1))) == [.missed, .success])
        #expect(snapshot.lastDoneDay(on: day(after: 1)) == day.storedDay())
        #expect(snapshot.lastDoneDay(on: day(after: -1)) == nil)
    }

    @Test func 이번_주의_마친_일정과_전체_일정을_센다() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let snapshot = WidgetSnapshot(logs: [
            WorkoutLog(date: day(after: -1), exercise: "백스쿼트", status: .success),
            WorkoutLog(date: day, exercise: "백스쿼트", status: .failure),
            WorkoutLog(date: day(after: 6), exercise: "풀업"),
            WorkoutLog(date: day(after: 7), exercise: "풀업"),
        ], records: [], today: day)
        let progress = snapshot.weekProgress(on: day, calendar: calendar)
        #expect(progress.done == 1)
        #expect(progress.total == 2)
    }

    @Test func 일정보다_앞서_수행한_같은_종목의_기록을_최근_것부터_세_개_찾는다() {
        let log = WorkoutLog(date: day, exercise: "백스쿼트")
        // 받은 일정은 최신 운동일부터 정렬되어 있다.
        let logs = [
            WorkoutLog(date: day(after: 1), exercise: "백스쿼트", load: "미래", status: .success), log,
            WorkoutLog(date: day(after: -1), exercise: "백스쿼트 ", load: "1", status: .failure),
            WorkoutLog(date: day(after: -2), exercise: "백스쿼트", load: "미수행"),
            WorkoutLog(date: day(after: -2), exercise: "풀업", load: "다른 종목", status: .success),
            WorkoutLog(date: day(after: -3), exercise: "백스쿼트", load: "2", result: "가볍다"),
            WorkoutLog(date: day(after: -4), exercise: "백스쿼트", load: "3", status: .success),
            WorkoutLog(date: day(after: -5), exercise: "백스쿼트", load: "4", status: .success),
        ]
        #expect(log.previousPerformances(in: logs).map(\.load) == ["1", "2", "3"])
    }
}
