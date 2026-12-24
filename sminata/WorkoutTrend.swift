//

import Foundation

/// 일정을 마친 날로 계산한 운동 추이와 종목별 빈도. 저장하지 않는다.
/// 부하는 단위가 다양해 합칠 수 없으므로 날짜만 센다.
struct WorkoutTrend {
    enum Unit: CaseIterable {
        case week
        case month

        var title: String {
            switch self {
            case .week: "주"
            case .month: "월"
            }
        }

        fileprivate var component: Calendar.Component {
            switch self {
            case .week: .weekOfYear
            case .month: .month
            }
        }
    }

    /// 한 주나 한 달 동안 운동한 날 수.
    struct Period: Equatable {
        let start: Date
        let dayCount: Int
    }

    struct WeekComparison: Equatable {
        let dayCount: Int
        /// 지난 주마다 오늘과 같은 요일까지 운동한 날 수의 평균.
        let average: Double
        /// 평균에 넣은 주의 수.
        let weekCount: Int
    }

    struct MonthComparison: Equatable {
        let dayCount: Int
        /// 지난달에 오늘과 같은 날짜까지 운동한 날 수.
        let previousDayCount: Int
    }

    /// 종목별 빈도를 세는 기간. 오늘을 포함해 거꾸로 센다.
    enum Range: CaseIterable {
        case fourWeeks
        case twelveWeeks
        case year
        case all

        var title: String {
            switch self {
            case .fourWeeks: "4주"
            case .twelveWeeks: "12주"
            case .year: "1년"
            case .all: "전체"
            }
        }
    }

    enum Order: CaseIterable {
        case mostFrequent
        case leastRecent

        var title: String {
            switch self {
            case .mostFrequent: "많이 한 순"
            case .leastRecent: "오래된 순"
            }
        }
    }

    struct Frequency: Equatable {
        let exercise: String
        let dayCount: Int
        let lastDay: Date
    }

    private let today: Date
    private let calendar: Calendar
    /// 운동한 날의 시작 시각.
    private let days: Set<Date>
    private let daysByExercise: [String: Set<Date>]

    init(logs: [WorkoutLog], today: Date, calendar: Calendar = .current) {
        self.today = today
        self.calendar = calendar
        var daysByExercise: [String: Set<Date>] = [:]
        for log in logs where Self.isPerformed(log, by: today) {
            daysByExercise[Self.name(of: log), default: []].insert(log.date)
        }
        days = daysByExercise.values.reduce(into: []) { $0.formUnion($1) }
        daysByExercise[""] = nil
        self.daysByExercise = daysByExercise
    }

    /// 한 종목을 마친 일정 전체. 최신 운동일부터 정렬한다.
    static func performances(of exercise: String, in logs: [WorkoutLog], today: Date) -> [WorkoutLog] {
        logs.filter { name(of: $0) == exercise && isPerformed($0, by: today) }.sorted(using: WorkoutLog.listOrder)
    }

    /// 오늘까지 마친 일정인지.
    private static func isPerformed(_ log: WorkoutLog, by today: Date) -> Bool {
        log.storedDay <= today.storedDay() && log.progress(on: log.date).isDone
    }

    private static func name(of log: WorkoutLog) -> String {
        log.exercise.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 진행 중인 기간을 포함한 최근 12주나 12개월. 지난 기간부터 정렬되어 있다.
    func periods(by unit: Unit) -> [Period] {
        (0..<12).reversed().map { offset in
            let interval = interval(of: unit, before: offset)
            return Period(start: interval.start, dayCount: dayCount(from: interval.start, to: interval.end))
        }
    }

    /// 이번 주를 최근 8주와 비교한다. 첫 운동을 한 주보다 앞선 주는 빼고, 비교할 주가 없으면 `nil`이다.
    var weekComparison: WeekComparison? {
        guard let firstDay = days.min() else { return nil }
        let start = interval(of: .week, before: 0).start
        let elapsed = calendar.dateComponents([.day], from: start, to: today).day! + 1
        let counts = (1...8)
            .map { interval(of: .week, before: $0) }
            .filter { $0.end > firstDay }
            .map { dayCount(from: $0.start, to: calendar.date(byAdding: .day, value: elapsed, to: $0.start)!) }
        guard !counts.isEmpty else { return nil }
        return WeekComparison(
            dayCount: dayCount(from: start, to: .distantFuture),
            average: Double(counts.reduce(0, +)) / Double(counts.count),
            weekCount: counts.count
        )
    }

    /// 이번 달을 지난달의 같은 날짜까지와 비교한다. 지난달까지 운동한 날이 없으면 `nil`이다.
    var monthComparison: MonthComparison? {
        let start = interval(of: .month, before: 0).start
        guard let firstDay = days.min(), firstDay < start else { return nil }
        let elapsed = calendar.dateComponents([.day], from: start, to: today).day! + 1
        let previous = interval(of: .month, before: 1)
        // 지난달이 더 짧으면 말일까지 센다.
        let end = min(calendar.date(byAdding: .day, value: elapsed, to: previous.start)!, previous.end)
        return MonthComparison(
            dayCount: dayCount(from: start, to: .distantFuture),
            previousDayCount: dayCount(from: previous.start, to: end)
        )
    }

    /// 종목마다 운동한 날 수와 마지막으로 한 날. 순서가 같으면 이름순이다.
    func frequencies(in range: Range, by order: Order) -> [Frequency] {
        let start = start(of: range)
        return daysByExercise
            .compactMap { exercise, days in
                let days = days.filter { $0 >= start }
                return days.max().map { Frequency(exercise: exercise, dayCount: days.count, lastDay: $0) }
            }
            .sorted {
                switch order {
                case .mostFrequent: ($1.dayCount, $0.exercise) < ($0.dayCount, $1.exercise)
                case .leastRecent: ($0.lastDay, $0.exercise) < ($1.lastDay, $1.exercise)
                }
            }
    }

    private func start(of range: Range) -> Date {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        return switch range {
        case .fourWeeks: calendar.date(byAdding: .day, value: -28, to: tomorrow)!
        case .twelveWeeks: calendar.date(byAdding: .day, value: -84, to: tomorrow)!
        case .year: calendar.date(byAdding: .year, value: -1, to: tomorrow)!
        case .all: .distantPast
        }
    }

    /// 오늘이 든 기간에서 `offset`번째 앞선 기간.
    private func interval(of unit: Unit, before offset: Int) -> DateInterval {
        let current = calendar.dateInterval(of: unit.component, for: today)!
        let day = calendar.date(byAdding: unit.component, value: -offset, to: current.start)!
        return calendar.dateInterval(of: unit.component, for: day)!
    }

    private func dayCount(from start: Date, to end: Date) -> Int {
        days.count { $0 >= start && $0 < end }
    }
}
