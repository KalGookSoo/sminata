//

import Foundation
import Testing
@testable import sminata

@MainActor
struct WorkoutCheckingTests {
    private let order = (0..<5).map { _ in UUID() }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
    }

    @Test func 누르면_앞선_선택을_두고_하나씩_켜고_끈다() {
        var checking = WorkoutChecking()
        checking.press(order[0])
        checking.press(order[2])
        #expect(checking.ids == [order[0], order[2]])
        checking.press(order[0])
        #expect(checking.ids == [order[2]])
    }

    @Test(arguments: [(1, 3), (3, 1)])
    func 마지막으로_누른_일정부터_화면_순서대로_더한다(start: Int, end: Int) {
        var checking = WorkoutChecking()
        checking.press(order[4])
        checking.press(order[start])
        checking.extend(to: order[end], in: order)
        #expect(checking.ids == Set(order[1...4]))
    }

    @Test func 이어서_범위를_고르면_새로_누른_일정에서_시작한다() {
        var checking = WorkoutChecking()
        checking.press(order[1])
        checking.extend(to: order[2], in: order)
        checking.extend(to: order[4], in: order)
        #expect(checking.ids == Set(order[1...4]))
    }

    @Test func 시작점이_화면에_없으면_누른_일정만_더한다() {
        var checking = WorkoutChecking()
        checking.press(order[0])
        checking.extend(to: order[3], in: Array(order[2...]))
        #expect(checking.ids == [order[0], order[3]])
    }

    @Test func 더블_클릭하면_누르기_전으로_되돌린다() {
        var checking = WorkoutChecking()
        checking.press(order[0])
        checking.press(order[0])
        checking.undoPress()
        #expect(checking.ids == [order[0]])
        checking.extend(to: order[3], in: order)
        checking.undoPress()
        #expect(checking.ids == [order[0]])
    }

    @Test func 묶음을_모두_고르거나_해제하고_나머지는_둔다() {
        var checking = WorkoutChecking()
        checking.press(order[0])
        checking.press(order[3])
        checking.toggleAll([order[3], order[4]])
        #expect(checking.ids == [order[0], order[3], order[4]])
        checking.toggleAll([order[3], order[4]])
        #expect(checking.ids == [order[0]])
    }

    @Test func 지운_일정만_선택에서_뺀다() {
        var checking = WorkoutChecking()
        checking.press(order[0])
        checking.press(order[1])
        checking.remove([order[1], order[2]])
        #expect(checking.ids == [order[0]])
    }

    @Test func 같은_날의_일정은_하루로_센다() {
        let logs = [date(2026, 12, 25), date(2026, 12, 23), date(2026, 12, 23), date(2025, 12, 31)]
            .map { WorkoutLog(date: $0, exercise: "백스쿼트") }
        #expect(WorkoutLog.dayCount(of: logs) == 3)
    }

    @Test func 오늘로_이동하면_오늘이나_가까운_다음_날이나_최근_날을_보여_준다() {
        let today = date(2026, 12, 24)
        let past = [date(2026, 12, 20), date(2026, 12, 23)]
        let future = [date(2027, 1, 3), date(2026, 12, 26)]
        #expect(WorkoutLog.dayToShow(in: future + [today] + past, today: today) == today)
        #expect(WorkoutLog.dayToShow(in: future + past, today: today) == date(2026, 12, 26))
        #expect(WorkoutLog.dayToShow(in: past, today: today) == date(2026, 12, 23))
        #expect(WorkoutLog.dayToShow(in: [], today: today) == nil)
    }

    @Test func 날짜_제목은_오늘에만_오늘을_함께_적는다() {
        let today = date(2026, 12, 24)
        #expect(today.dayTitle(today: today).hasPrefix("오늘 · "))
        #expect(!date(2026, 12, 23).dayTitle(today: today).contains("오늘"))
    }
}
