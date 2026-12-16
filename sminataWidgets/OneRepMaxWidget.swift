//

import AppIntents
import SwiftUI
import WidgetKit

nonisolated struct ExerciseOptionsProvider: DynamicOptionsProvider {
    func results() async throws -> [String] {
        WidgetSnapshot.load().records.map(\.exercise).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}

struct OneRepMaxWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "1RM"
    static let description = IntentDescription("보여 줄 종목을 고릅니다.")

    @Parameter(title: "종목", description: "비워 두면 가장 최근에 달성한 종목을 보여 줍니다.", optionsProvider: ExerciseOptionsProvider())
    var exercise: String?
}

nonisolated struct OneRepMaxEntry: TimelineEntry {
    let date: Date
    /// 위젯 편집에서 고른 종목. 고르지 않았으면 `nil`이다.
    let exercise: String?
    let record: WidgetSnapshot.Record?
}

nonisolated struct OneRepMaxProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> OneRepMaxEntry {
        OneRepMaxEntry(
            date: .now, exercise: nil, record: .init(exercise: "백스쿼트", load: "100kg", storedDay: Date.now.storedDay())
        )
    }

    func snapshot(for configuration: OneRepMaxWidgetIntent, in context: Context) async -> OneRepMaxEntry {
        context.isPreview ? placeholder(in: context) : await entry(for: configuration)
    }

    func timeline(for configuration: OneRepMaxWidgetIntent, in context: Context) async -> Timeline<OneRepMaxEntry> {
        // 날짜가 지나도 내용이 바뀌지 않으므로, 앱이 갱신할 때까지 그대로 둔다.
        Timeline(entries: [await entry(for: configuration)], policy: .never)
    }

    @MainActor private func entry(for configuration: OneRepMaxWidgetIntent) -> OneRepMaxEntry {
        let records = WidgetSnapshot.load().records
        let record = if let exercise = configuration.exercise {
            records.first { $0.exercise == exercise }
        } else {
            records.first
        }
        return OneRepMaxEntry(date: .now, exercise: configuration.exercise, record: record)
    }
}

struct OneRepMaxWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "oneRepMax", intent: OneRepMaxWidgetIntent.self, provider: OneRepMaxProvider()
        ) { entry in
            OneRepMaxWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("1RM")
        .description("고른 종목의 최신 1RM을 보여 줍니다.")
        .supportedFamilies([.systemSmall])
    }
}

private struct OneRepMaxWidgetView: View {
    let entry: OneRepMaxEntry

    var body: some View {
        if let record = entry.record {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(record.exercise)
                    .font(.headline)
                    .lineLimit(2)
                Spacer(minLength: 0)
                Text("1RM")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(record.load)
                    .font(.title.weight(.semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                Text(record.storedDay.localDay(), format: .dateTime.year().month().day())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .monospacedDigit()
            .privacySensitive()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetURL(WidgetLink.exercise(record.exercise).url)
        } else {
            VStack(spacing: Spacing.medium) {
                Image(systemName: "trophy")
                    .font(.title)
                    .accessibilityHidden(true)
                if let exercise = entry.exercise {
                    Text(exercise)
                        .font(.headline)
                        .lineLimit(2)
                        .privacySensitive()
                }
                Text("1RM 기록이 없습니다").font(.caption)
            }
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
    }
}
