//

import AppIntents
import SwiftUI
import WidgetKit

nonisolated struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot

    /// 지금과 자정. 자정이 지나면 앱을 열지 않아도 새 날짜의 내용으로 바뀐다.
    static func dates() -> (now: Date, tomorrow: Date) {
        let calendar = Calendar.current
        return (.now, calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: .now)!))
    }
}

/// 설정할 것이 없는 위젯에 쓴다.
nonisolated struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: .now, snapshot: .sample())
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : SnapshotEntry(date: .now, snapshot: .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let (now, tomorrow) = SnapshotEntry.dates()
        let entries = [now, tomorrow].map { SnapshotEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .after(tomorrow)))
    }
}

nonisolated struct ConfiguredEntry<Configuration: WidgetConfigurationIntent>: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let configuration: Configuration
}

/// 위젯 편집에서 종목 등을 고르는 위젯에 쓴다.
nonisolated struct ConfiguredProvider<Intent: WidgetConfigurationIntent>: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> ConfiguredEntry<Intent> {
        ConfiguredEntry(date: .now, snapshot: .sample(), configuration: Intent())
    }

    func snapshot(for configuration: Intent, in context: Context) async -> ConfiguredEntry<Intent> {
        context.isPreview
            ? placeholder(in: context)
            : ConfiguredEntry(date: .now, snapshot: .load(), configuration: configuration)
    }

    func timeline(for configuration: Intent, in context: Context) async -> Timeline<ConfiguredEntry<Intent>> {
        let snapshot = WidgetSnapshot.load()
        let (now, tomorrow) = SnapshotEntry.dates()
        let entries = [now, tomorrow].map { ConfiguredEntry(date: $0, snapshot: snapshot, configuration: configuration) }
        return Timeline(entries: entries, policy: .after(tomorrow))
    }
}

nonisolated extension WidgetSnapshot {
    /// 위젯 갤러리에서 보여 줄 예시.
    static func sample(on date: Date = .now) -> WidgetSnapshot {
        let today = date.storedDay()
        func day(_ offset: Int) -> Date { today.addingTimeInterval(TimeInterval(offset) * 86400) }
        func workout(
            _ offset: Int, _ exercise: String, _ load: String, _ reps: String, _ sets: String,
            _ progress: WorkoutProgress = .planned, result: String = ""
        ) -> Workout {
            Workout(
                id: UUID(), storedDay: day(offset), exercise: exercise, load: load, reps: reps, sets: sets,
                result: result, progress: progress
            )
        }
        func record(_ exercise: String, _ values: [Double], _ offset: Int) -> Record {
            let points = values.enumerated().map { index, value in
                Record.Point(storedDay: day(offset - (values.count - 1 - index) * 28), value: value)
            }
            return Record(
                exercise: exercise, load: "\(Int(values.last!))kg", storedDay: day(offset), points: points, unit: "kg"
            )
        }
        // 일주일에 서너 번 운동한 기록.
        let past = (1...180).filter { [0, 2, 4].contains($0 % 7) || $0 % 11 == 0 }.reversed().map {
            Day(storedDay: day(-$0), progresses: Array(repeating: .success, count: 1 + $0 % 3), hasRecord: $0 % 28 == 4)
        }
        return WidgetSnapshot(
            workouts: [
                workout(0, "백스쿼트", "80kg", "5", "5", .success),
                workout(0, "벤치프레스", "60kg", "5", "5"),
                workout(0, "풀업", "", "8", "3"),
                workout(2, "데드리프트", "110kg", "3", "5"),
                workout(2, "바벨로우", "55kg", "8", "4"),
                workout(4, "프론트스쿼트", "65kg", "5", "5"),
            ],
            records: [
                record("백스쿼트", [80, 85, 92.5, 95, 100], -4),
                record("데드리프트", [110, 120, 130], -20),
            ],
            performances: [
                workout(-3, "벤치프레스", "57.5kg", "5", "5", .success, result: "마지막 세트까지 여유 있음"),
                workout(-7, "벤치프레스", "55kg", "5", "5", .success),
                workout(-14, "벤치프레스", "57.5kg", "5", "5", .failure, result: "5세트 3회"),
            ],
            days: past + [
                Day(storedDay: today, progresses: [.success, .planned, .planned], hasRecord: false),
                Day(storedDay: day(2), progresses: [.planned, .planned], hasRecord: false),
                Day(storedDay: day(4), progresses: [.planned], hasRecord: false),
            ]
        )
    }
}

nonisolated extension Date {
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
}

extension WidgetFamily {
    /// 잠금 화면의 직사각형 위젯인지. Mac에는 없다.
    var isAccessoryRectangular: Bool {
#if os(iOS)
        self == .accessoryRectangular
#else
        false
#endif
    }
}

/// 보여 줄 내용이 없을 때의 안내.
struct WidgetEmptyView: View {
    let title: String
    let systemImage: String
    /// 위젯 편집에서 고른 종목.
    var exercise: String?

    var body: some View {
        VStack(spacing: Spacing.medium) {
            Image(systemName: systemImage)
                .font(.title)
                .accessibilityHidden(true)
            if let exercise {
                Text(exercise)
                    .font(.headline)
                    .lineLimit(2)
                    .privacySensitive()
            }
            Text(title).font(.caption)
        }
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension WidgetSnapshot.Workout {
    /// 부하, 횟수, 세트 수. 빈 항목은 뺀다.
    var summary: String {
        [load, reps.isEmpty ? "" : "횟수 \(reps)", sets.isEmpty ? "" : "세트 \(sets)"]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}
