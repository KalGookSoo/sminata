//

import Foundation

// 시간대를 바꿔도 날짜가 밀리지 않도록, 연월일을 UTC 자정으로 바꿔 저장한다.
nonisolated extension Date {
    func storedDay(in timeZone: TimeZone = .current) -> Date {
        movingDay(from: timeZone, to: .gmt)
    }

    func localDay(in timeZone: TimeZone = .current) -> Date {
        movingDay(from: .gmt, to: timeZone)
    }

    private func movingDay(from source: TimeZone, to target: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = source
        let day = calendar.dateComponents([.era, .year, .month, .day], from: self)
        calendar.timeZone = target
        return calendar.date(from: day)!
    }
}
