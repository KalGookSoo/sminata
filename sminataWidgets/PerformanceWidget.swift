//

import AppIntents
import SwiftUI
import WidgetKit

nonisolated struct PerformedExerciseOptionsProvider: DynamicOptionsProvider {
    func results() async throws -> [String] {
        Set(WidgetSnapshot.load().performances.map(\.exercise)).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}

struct PerformanceWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "지난 기록"
    static let description = IntentDescription("보여 줄 종목을 고릅니다.")

    @Parameter(title: "종목", description: "비워 두면 오늘 할 종목의 지난 기록을 보여 줍니다.", optionsProvider: PerformedExerciseOptionsProvider())
    var exercise: String?
}

struct PerformanceWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "performance", intent: PerformanceWidgetIntent.self, provider: ConfiguredProvider()
        ) { entry in
            PerformanceWidgetView(
                date: entry.date,
                performances: entry.snapshot.performances(of: entry.configuration.exercise, on: entry.date),
                exercise: entry.configuration.exercise
            )
            .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("지난 기록")
        .description("오늘 할 종목을 지난번에 얼마나 했는지 보여 줍니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemSmall, .systemMedium, .accessoryRectangular]
#else
        [.systemSmall, .systemMedium]
#endif
    }
}

private struct PerformanceWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let date: Date
    /// 한 종목의 기록. 최근에 수행한 것부터 정렬되어 있다.
    let performances: [WidgetSnapshot.Workout]
    let exercise: String?

    var body: some View {
        if let last = performances.first {
            content(last)
                .monospacedDigit()
                .privacySensitive()
                .widgetURL(WidgetLink.workout(last.id).url)
        } else if family.isAccessoryRectangular {
            Text("지난 기록 없음")
        } else {
            WidgetEmptyView(title: "지난 기록이 없습니다", systemImage: "clock.arrow.circlepath", exercise: exercise)
        }
    }

    @ViewBuilder
    private func content(_ last: WidgetSnapshot.Workout) -> some View {
        switch family {
        case _ where family.isAccessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text("지난 기록 · \(last.storedDay.relativeDay(to: date))").font(.caption)
                Text(last.exercise).font(.headline)
                Text(last.summary.isEmpty ? last.progress.title : last.summary)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        case .systemSmall:
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(last.exercise)
                    .font(.headline)
                    .lineLimit(2)
                Text(last.storedDay.relativeDay(to: date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text(last.load.isEmpty ? last.summary : last.load)
                    .font(.title2.weight(.semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                if !last.load.isEmpty {
                    Text([last.reps, last.sets].filter { !$0.isEmpty }.joined(separator: " × "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .accessibilityLabel("횟수 \(last.reps), 세트 \(last.sets)")
                }
                StatusBadge(progress: last.progress)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        default:
            ViewThatFits(in: .vertical) {
                rows(3)
                rows(2)
                rows(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func rows(_ limit: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text(performances[0].exercise)
                .font(.headline)
                .lineLimit(1)
            ForEach(performances.prefix(limit)) { workout in
                Link(destination: WidgetLink.workout(workout.id).url) {
                    HStack(spacing: Spacing.medium) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text([workout.storedDay.relativeDay(to: date), workout.summary].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.subheadline)
                            if !workout.result.isEmpty {
                                Text(workout.result)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        StatusBadge(progress: workout.progress).fixedSize()
                    }
                }
            }
        }
    }
}
