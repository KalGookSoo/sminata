//

import Foundation
import Testing
@testable import sminata

@MainActor
struct WorkoutTrendTests {
    private func calendar(firstWeekday: Int = 2) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar().date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func done(_ date: Date, _ exercise: String = "백스쿼트") -> WorkoutLog {
        WorkoutLog(date: date, exercise: exercise, status: .success)
    }

    private func trend(_ logs: [WorkoutLog], today: Date, firstWeekday: Int = 2) -> WorkoutTrend {
        WorkoutTrend(logs: logs, today: today, calendar: calendar(firstWeekday: firstWeekday))
    }

    @Test func 주별_추이는_운동하지_않은_주를_0으로_담고_주_시작_요일을_따른다() {
        // 2026년 3월 1일은 일요일, 4일은 수요일이다.
        let logs = [done(day(2026, 3, 1)), done(day(2026, 3, 2)), done(day(2026, 2, 16))]
        let monday = trend(logs, today: day(2026, 3, 4)).periods(by: .week)
        #expect(monday.count == 12)
        #expect(monday.last?.start == day(2026, 3, 2))
        #expect(monday.map(\.dayCount) == [0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1])

        let sunday = trend(logs, today: day(2026, 3, 4), firstWeekday: 1).periods(by: .week)
        #expect(sunday.last?.start == day(2026, 3, 1))
        #expect(sunday.map(\.dayCount) == [0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 2])
    }

    @Test func 연도가_바뀌어도_주와_달을_이어서_센다() {
        // 2025년 12월 29일부터 2026년 1월 4일까지가 한 주다.
        let trend = trend(
            [done(day(2025, 12, 28)), done(day(2025, 12, 31)), done(day(2026, 1, 1)), done(day(2025, 1, 31))],
            today: day(2026, 1, 2)
        )
        #expect(trend.periods(by: .week).suffix(2).map(\.dayCount) == [1, 2])
        let months = trend.periods(by: .month)
        #expect(months.first?.start == day(2025, 2, 1))
        #expect(months.last?.start == day(2026, 1, 1))
        #expect(months.map(\.dayCount) == [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 1])
    }

    @Test func 연속_주와_같은_기준으로_주를_나눈다() {
        let logs = [done(day(2026, 3, 1)), done(day(2026, 3, 4)), done(day(2026, 2, 18))]
        for firstWeekday in 1...7 {
            let calendar = calendar(firstWeekday: firstWeekday)
            let periods = WorkoutTrend(logs: logs, today: day(2026, 3, 4), calendar: calendar).periods(by: .week)
            let streak = WidgetSnapshot(logs: logs, records: []).weekStreak(on: day(2026, 3, 4), calendar: calendar)
            #expect(periods.reversed().prefix { $0.dayCount > 0 }.count == streak)
        }
    }

    @Test func 마친_일정만_부하와_관계없이_하루로_센다() {
        let today = day(2026, 3, 4)
        let trend = trend([
            WorkoutLog(date: today, exercise: "백스쿼트", load: "100kg", reps: "5", sets: "5", status: .success),
            WorkoutLog(date: today, exercise: "로잉", load: "500m", status: .failure),
            WorkoutLog(date: today, exercise: "풀업", result: "가볍다"),
            WorkoutLog(date: day(2026, 3, 3), exercise: "바이크", load: "20cal", status: .success),
            // 예정, 미수행, 오늘 이후의 일정은 세지 않는다.
            WorkoutLog(date: today, exercise: "런지"),
            WorkoutLog(date: day(2026, 3, 2), exercise: "런지"),
            done(day(2026, 3, 5)),
        ], today: today)
        #expect(trend.periods(by: .week).last?.dayCount == 2)
        #expect(trend.periods(by: .month).last?.dayCount == 2)
        #expect(trend.frequencies(in: .all, by: .mostFrequent).map(\.exercise) == ["로잉", "바이크", "백스쿼트", "풀업"])
        #expect(trend.frequencies(in: .all, by: .mostFrequent).allSatisfy { $0.dayCount == 1 && $0.lastDay <= today })
    }

    @Test func 이번_주를_지난_8주의_같은_요일까지와_비교한다() {
        // 오늘은 수요일이다. 지난주 목요일은 비교에 넣지 않는다.
        let today = day(2026, 3, 4)
        let old = (1...9).map { done(calendar().date(byAdding: .day, value: -7 * $0, to: today)!) }
        let logs = old + [done(day(2026, 2, 23)), done(day(2026, 2, 26)), done(today), done(day(2026, 3, 5))]
        #expect(trend(logs, today: today).weekComparison == .init(dayCount: 1, average: 1.125, weekCount: 8))
    }

    @Test func 첫_운동을_한_주보다_앞선_주는_평균에서_뺀다() {
        let today = day(2026, 3, 4)
        // 첫 운동은 두 주 전 금요일이다. 그 주는 수요일까지 0일이지만 평균에 넣는다.
        let logs = [done(day(2026, 2, 20)), done(day(2026, 2, 23))]
        #expect(trend(logs, today: today).weekComparison == .init(dayCount: 0, average: 0.5, weekCount: 2))
        // 첫 운동이 지난주 마지막 날이면 지난주만 비교한다.
        #expect(trend([done(day(2026, 3, 1))], today: today).weekComparison?.weekCount == 1)
        // 이번 주에 시작했거나 운동한 적이 없으면 비교하지 않는다.
        #expect(trend([done(day(2026, 3, 2))], today: today).weekComparison == nil)
        #expect(trend([], today: today).weekComparison == nil)
    }

    @Test func 이번_달을_지난달의_같은_날짜까지와_비교한다() {
        let logs = [done(day(2026, 2, 4)), done(day(2026, 2, 5)), done(day(2026, 2, 28)), done(day(2026, 3, 1))]
        #expect(trend(logs, today: day(2026, 3, 4)).monthComparison == .init(dayCount: 1, previousDayCount: 1))
        // 2월에는 31일이 없으므로 말일까지 세고, 3월의 날짜는 넣지 않는다.
        #expect(trend(logs, today: day(2026, 3, 31)).monthComparison == .init(dayCount: 1, previousDayCount: 3))
        // 1월은 지난해 12월과 비교한다.
        #expect(trend([done(day(2025, 12, 2))], today: day(2026, 1, 2)).monthComparison == .init(dayCount: 0, previousDayCount: 1))
        // 첫 운동이 지난달의 같은 날짜보다 늦어도 지난달에 있으면 비교한다.
        #expect(trend([done(day(2026, 2, 28))], today: day(2026, 3, 4)).monthComparison == .init(dayCount: 0, previousDayCount: 0))
        #expect(trend([done(day(2026, 3, 1))], today: day(2026, 3, 4)).monthComparison == nil)
        #expect(trend([], today: day(2026, 3, 4)).monthComparison == nil)
    }

    @Test func 같은_날_같은_종목은_하루로_세고_이름은_앞뒤_공백만_뺀다() {
        let today = day(2026, 3, 4)
        let frequencies = trend([
            done(today), done(today, " 백스쿼트\n"), done(day(2026, 3, 2)),
            done(today, "백 스쿼트"), done(today, " "),
        ], today: today).frequencies(in: .all, by: .mostFrequent)
        #expect(frequencies == [
            .init(exercise: "백스쿼트", dayCount: 2, lastDay: today),
            .init(exercise: "백 스쿼트", dayCount: 1, lastDay: today),
        ])
    }

    @Test func 종목별_빈도의_기간은_오늘을_포함해_거꾸로_센다() {
        let today = day(2026, 3, 4)
        func names(_ range: WorkoutTrend.Range) -> [String] {
            trend([
                done(day(2026, 2, 5), "4주 첫날"), done(day(2026, 2, 4), "4주 전날"),
                done(day(2025, 12, 11), "12주 첫날"), done(day(2025, 12, 10), "12주 전날"),
                done(day(2025, 3, 5), "1년 첫날"), done(day(2025, 3, 4), "1년 전날"),
            ], today: today).frequencies(in: range, by: .leastRecent).map(\.exercise)
        }
        #expect(names(.fourWeeks) == ["4주 첫날"])
        #expect(names(.twelveWeeks) == ["12주 첫날", "4주 전날", "4주 첫날"])
        #expect(names(.year) == ["1년 첫날", "12주 전날", "12주 첫날", "4주 전날", "4주 첫날"])
        #expect(names(.all).count == 6)
    }

    @Test func 종목별_빈도를_정렬하고_순서가_같으면_이름순으로_둔다() {
        let today = day(2026, 3, 4)
        let trend = trend([
            done(day(2026, 3, 1), "다"), done(day(2026, 3, 2), "다"),
            done(day(2026, 3, 3), "나"), done(day(2026, 3, 3), "가"), done(day(2026, 2, 28), "라"),
        ], today: today)
        #expect(trend.frequencies(in: .all, by: .mostFrequent).map(\.exercise) == ["다", "가", "나", "라"])
        #expect(trend.frequencies(in: .all, by: .leastRecent).map(\.exercise) == ["라", "다", "가", "나"])
    }

    @Test func 한_종목을_마친_일정만_최신순으로_모은다() {
        let today = day(2026, 3, 4)
        let logs = [
            WorkoutLog(date: day(2024, 1, 1), exercise: "백스쿼트", load: "1", status: .success),
            WorkoutLog(date: today, exercise: " 백스쿼트\n", load: "4", status: .failure, createdAt: today.addingTimeInterval(1)),
            WorkoutLog(date: today, exercise: "백스쿼트", load: "3", result: "가볍다", createdAt: today),
            WorkoutLog(date: day(2026, 3, 3), exercise: "백스쿼트", load: "2", status: .success),
            // 이름이 다르거나 예정, 미수행, 오늘 이후인 일정은 뺀다.
            WorkoutLog(date: today, exercise: "백 스쿼트", load: "다른 종목", status: .success),
            WorkoutLog(date: today, exercise: "백스쿼트", load: "예정"),
            WorkoutLog(date: day(2026, 3, 2), exercise: "백스쿼트", load: "미수행"),
            WorkoutLog(date: day(2026, 3, 5), exercise: "백스쿼트", load: "미래", status: .success),
        ]
        #expect(WorkoutTrend.performances(of: "백스쿼트", in: logs, today: today).map(\.load) == ["3", "4", "2", "1"])
        #expect(WorkoutTrend.performances(of: "풀업", in: logs, today: today).isEmpty)
    }

    @Test func 한_종목의_달별_운동한_날_수를_센다() {
        let today = day(2026, 3, 4)
        let logs = [
            done(today), done(today, "백스쿼트 "), done(day(2026, 3, 1)), done(day(2026, 1, 31)), done(day(2025, 3, 31)),
            done(day(2026, 3, 2), "풀업"), done(day(2026, 2, 2), "풀업"),
        ]
        let performances = WorkoutTrend.performances(of: "백스쿼트", in: logs, today: today)
        #expect(trend(performances, today: today).periods(by: .month).map(\.dayCount) == [0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 2])
    }
}
