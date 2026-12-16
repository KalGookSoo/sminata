//

import Foundation
import Testing
@testable import sminata

@MainActor
struct CalendarGridTests {
    private func calendar(firstWeekday: Int) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day))!
    }

    @Test func 한_달을_앞뒤_달의_날짜까지_주_단위로_채운다() {
        // 2026년 12월 1일은 화요일, 31일은 목요일이다.
        let weeks = CalendarGrid.month(containing: date(2026, 12, 16), calendar: calendar(firstWeekday: 1))
        #expect(weeks.count == 5)
        #expect(weeks.allSatisfy { $0.count == 7 })
        #expect(weeks.first?.first == date(2026, 11, 29))
        #expect(weeks.last?.last == date(2027, 1, 2))
    }

    @Test func 한_주의_시작_요일을_따른다() {
        let sunday = CalendarGrid.week(containing: date(2026, 12, 16), calendar: calendar(firstWeekday: 1))
        let monday = CalendarGrid.week(containing: date(2026, 12, 16), calendar: calendar(firstWeekday: 2))
        #expect(sunday.first == date(2026, 12, 13))
        #expect(monday.first == date(2026, 12, 14))
    }
}
