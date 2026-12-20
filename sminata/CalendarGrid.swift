//

import Foundation

/// 캘린더에 보여 줄 날짜. 한 주의 시작 요일은 받은 `calendar`를 따른다.
nonisolated enum CalendarGrid {
    /// 한 주의 시작 요일부터 늘어놓은 요일 이름. 같은 글자가 있을 수 있어 순서로 구분한다.
    static func weekdaySymbols(calendar: Calendar = .current) -> [(offset: Int, element: String)] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array((symbols[first...] + symbols[..<first]).enumerated())
    }

    static func week(containing day: Date, calendar: Calendar = .current) -> [Date] {
        let start = calendar.dateInterval(of: .weekOfYear, for: day)!.start
        return (0..<7).map { calendar.date(byAdding: .day, value: $0, to: start)! }
    }

    /// 한 달을 덮는 주. 첫 주와 마지막 주에는 앞뒤 달의 날짜도 들어간다.
    static func month(containing day: Date, calendar: Calendar = .current) -> [[Date]] {
        let month = calendar.dateInterval(of: .month, for: day)!
        var weeks: [[Date]] = []
        var day = month.start
        while day < month.end {
            let week = week(containing: day, calendar: calendar)
            weeks.append(week)
            day = calendar.date(byAdding: .day, value: 7, to: week[0])!
        }
        return weeks
    }
}
