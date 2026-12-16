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
        /// 운동일 당일에 본 상태.
        let progress: WorkoutProgress
    }

    struct Record: Codable, Equatable {
        let exercise: String
        let load: String
        let storedDay: Date
    }

    /// 오늘 이후의 일정. 운동일과 작성한 순서로 정렬되어 있다.
    var workouts: [Workout] = []
    /// 종목별 최신 1RM. 최근에 달성한 종목부터 정렬되어 있다.
    var records: [Record] = []

    func workouts(on date: Date) -> [Workout] {
        let day = date.storedDay()
        return workouts.filter { $0.storedDay == day }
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
    case exercise(String)

    var url: URL {
        var components = URLComponents()
        components.scheme = "sminata"
        switch self {
        case .today:
            components.host = "today"
        case .exercise(let name):
            components.host = "exercise"
            components.queryItems = [URLQueryItem(name: "name", value: name)]
        }
        return components.url!
    }

    init?(url: URL) {
        guard url.scheme == "sminata", let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        switch components.host {
        case "today":
            self = .today
        case "exercise":
            guard let name = components.queryItems?.first(where: { $0.name == "name" })?.value else { return nil }
            self = .exercise(name)
        default:
            return nil
        }
    }
}
