//

import Foundation
import WidgetKit

/// 위젯에 보여 줄 값. 앱이 App Group에 저장하고 위젯은 읽기만 한다.
/// 기록이 있는 저장소는 앱 안에 두어, 위젯을 추가해도 저장소와 iCloud 동기화가 바뀌지 않게 한다.
nonisolated struct WidgetSnapshot: Codable, Equatable {
    struct Workout: Codable, Equatable, Identifiable {
        let id: UUID
        let storedDay: Date
        let exercise: String
        let load: String
        let reps: String
        let sets: String
        let result: String
        /// 운동일 당일에 본 상태.
        let progress: WorkoutProgress
    }

    struct Record: Codable, Equatable {
        struct Point: Codable, Equatable {
            let storedDay: Date
            let value: Double
        }

        let exercise: String
        let load: String
        let storedDay: Date
        /// 무게로 읽을 수 있는 기록. 지난 날짜부터 정렬되어 있고 단위가 모두 같다.
        let points: [Point]
        let unit: String

        /// 직전 기록에서 바뀐 무게. 최신 기록을 무게로 읽을 수 없거나 직전 기록이 없으면 `nil`이다.
        var change: Double? {
            guard points.count > 1, Weight(load: load) != nil else { return nil }
            return points[points.count - 1].value - points[points.count - 2].value
        }
    }

    /// 일정이나 1RM이 있는 하루.
    struct Day: Codable, Equatable {
        let storedDay: Date
        /// 운동일 당일에 본 상태.
        let progresses: [WorkoutProgress]
        let hasRecord: Bool

        var doneCount: Int { progresses.count(where: \.isDone) }

        /// 날짜가 지났는데 결과가 없는 일정은 미수행으로 본다.
        func progresses(on date: Date) -> [WorkoutProgress] {
            let isPast = storedDay < date.storedDay()
            return progresses.map { $0 == .planned && isPast ? .missed : $0 }
        }
    }

    /// 오늘 이후의 일정. 운동일과 작성한 순서로 정렬되어 있다.
    var workouts: [Workout] = []
    /// 종목별 최신 1RM. 최근에 달성한 종목부터 정렬되어 있다.
    var records: [Record] = []
    /// 종목마다 최근에 수행한 일정 몇 개. 최근에 수행한 것부터 정렬되어 있다.
    var performances: [Workout] = []
    /// 일정이나 1RM이 있는 모든 날. 지난 날짜부터 정렬되어 있다.
    var days: [Day] = []

    func workouts(on date: Date) -> [Workout] {
        let day = date.storedDay()
        return workouts.filter { $0.storedDay == day }
    }

    /// 다음 날부터의 일정을 날짜별로 묶는다.
    func upcoming(after date: Date) -> [(storedDay: Date, workouts: [Workout])] {
        let day = date.storedDay()
        return Dictionary(grouping: workouts.filter { $0.storedDay > day }, by: \.storedDay)
            .sorted { $0.key < $1.key }
            .map { (storedDay: $0.key, workouts: $0.value) }
    }

    /// 종목을 고르지 않으면 오늘 남은 첫 일정의 종목을, 남은 일정이 없으면 가장 최근에 수행한 종목을 찾는다.
    func performances(of exercise: String?, on date: Date) -> [Workout] {
        let names = exercise.map { [$0] }
            ?? workouts(on: date).filter { $0.progress == .planned }.map(\.exercise) + performances.prefix(1).map(\.exercise)
        for name in names {
            let found = performances.filter { $0.exercise == name }
            if !found.isEmpty { return found }
        }
        return []
    }

    /// 한 번이라도 운동한 주가 몇 주째 이어지는지. 이번 주에 아직 운동하지 않았으면 지난주까지 센다.
    func weekStreak(on date: Date, calendar: Calendar = .current) -> Int {
        let start = { (day: Date) in calendar.dateInterval(of: .weekOfYear, for: day)!.start }
        let today = date.storedDay()
        let weeks = Set(days.filter { $0.doneCount > 0 && $0.storedDay <= today }.map { start($0.storedDay.localDay()) })
        let previous = { (week: Date) in start(calendar.date(byAdding: .day, value: -7, to: week)!) }
        var week = start(date)
        if !weeks.contains(week) { week = previous(week) }
        var count = 0
        while weeks.contains(week) {
            count += 1
            week = previous(week)
        }
        return count
    }

    /// 이번 주 일정 가운데 마친 수와 전체 수.
    func weekProgress(on date: Date, calendar: Calendar = .current) -> (done: Int, total: Int) {
        let week = Set(CalendarGrid.week(containing: date, calendar: calendar).map { $0.storedDay() })
        let days = days.filter { week.contains($0.storedDay) }
        return (days.reduce(0) { $0 + $1.doneCount }, days.reduce(0) { $0 + $1.progresses.count })
    }

    var daysByDate: [Date: Day] {
        Dictionary(days.map { ($0.storedDay, $0) }) { first, _ in first }
    }

    func lastDoneText(on date: Date) -> String {
        guard let day = lastDoneDay(on: date) else { return "아직 운동 기록이 없습니다" }
        return "마지막 운동 \(day.relativeDay(to: date))"
    }

    /// 마지막으로 운동한 날.
    func lastDoneDay(on date: Date) -> Date? {
        let today = date.storedDay()
        return days.last { $0.doneCount > 0 && $0.storedDay <= today }?.storedDay
    }

    private static var url: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.kr.me.seesaw.sminata")?
            .appending(path: "widgets.json")
    }

    static func load() -> WidgetSnapshot {
        guard let url, let data = try? Data(contentsOf: url) else { return WidgetSnapshot() }
        return (try? JSONDecoder().decode(WidgetSnapshot.self, from: data)) ?? WidgetSnapshot()
    }

    /// 바뀐 내용이 있을 때만 저장하고 위젯을 갱신한다.
    func save() throws {
        guard let url = Self.url, self != Self.load() else { return }
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// 위젯을 눌렀을 때 앱에서 열 화면.
nonisolated enum WidgetLink: Equatable {
    case today
    /// 캘린더에서 고를 날. `storedDay`로 나타낸다.
    case day(Date)
    case workout(UUID)
    case exercise(String)
    case addWorkout
    case addOneRepMax
    case percentage
    case unit

    var url: URL {
        var components = URLComponents()
        components.scheme = "sminata"
        switch self {
        case .today:
            components.host = "today"
        case .day(let day):
            components.host = "day"
            components.queryItems = [URLQueryItem(name: "time", value: String(Int(day.timeIntervalSince1970)))]
        case .workout(let id):
            components.host = "workout"
            components.queryItems = [URLQueryItem(name: "id", value: id.uuidString)]
        case .exercise(let name):
            components.host = "exercise"
            components.queryItems = [URLQueryItem(name: "name", value: name)]
        case .addWorkout:
            components.host = "add-workout"
        case .addOneRepMax:
            components.host = "add-1rm"
        case .percentage:
            components.host = "percentage"
        case .unit:
            components.host = "unit"
        }
        return components.url!
    }

    init?(url: URL) {
        guard url.scheme == "sminata", let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let value = { (name: String) in components.queryItems?.first { $0.name == name }?.value }
        switch components.host {
        case "today":
            self = .today
        case "day":
            guard let time = value("time").flatMap(Int.init) else { return nil }
            self = .day(Date(timeIntervalSince1970: TimeInterval(time)))
        case "workout":
            guard let id = value("id").flatMap(UUID.init) else { return nil }
            self = .workout(id)
        case "exercise":
            guard let name = value("name") else { return nil }
            self = .exercise(name)
        case "add-workout":
            self = .addWorkout
        case "add-1rm":
            self = .addOneRepMax
        case "percentage":
            self = .percentage
        case "unit":
            self = .unit
        default:
            return nil
        }
    }
}
