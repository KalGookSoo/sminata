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

    /// `storedDay`로 나타낸 날을 `date`에서 본 이름. 예: 오늘, 내일, 3일 전.
    func relativeDay(to date: Date) -> String {
        let days = Int((timeIntervalSince(date.storedDay()) / 86400).rounded())
        return switch days {
        case 0: "오늘"
        case 1: "내일"
        case -1: "어제"
        case 2...: "\(days)일 뒤"
        default: "\(-days)일 전"
        }
    }

    /// 일정 묶음의 제목에 적는 운동일. 오늘은 색 없이도 구분되도록 이름을 앞에 적는다.
    func dayTitle(today: Date) -> String {
        let title = formatted(.dateTime.year().month().day().weekday())
        return self == today ? "오늘 · \(title)" : title
    }

    private func movingDay(from source: TimeZone, to target: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = source
        let day = calendar.dateComponents([.era, .year, .month, .day], from: self)
        calendar.timeZone = target
        return calendar.date(from: day)!
    }
}
