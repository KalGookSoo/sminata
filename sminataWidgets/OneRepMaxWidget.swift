//

import AppIntents
import Charts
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

extension WidgetSnapshot {
    /// 고른 종목의 최신 1RM. 고르지 않으면 가장 최근에 달성한 종목의 1RM이다.
    func record(of exercise: String?) -> Record? {
        guard let exercise else { return records.first }
        return records.first { $0.exercise == exercise }
    }
}

struct OneRepMaxWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "oneRepMax", intent: OneRepMaxWidgetIntent.self, provider: ConfiguredProvider()
        ) { entry in
            OneRepMaxWidgetView(record: entry.snapshot.record(of: entry.configuration.exercise), exercise: entry.configuration.exercise)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("1RM")
        .description("고른 종목의 최신 1RM과 직전 기록에서 바뀐 무게를 보여 줍니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemSmall, .accessoryRectangular, .accessoryInline]
#else
        [.systemSmall]
#endif
    }
}

private struct OneRepMaxWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let record: WidgetSnapshot.Record?
    let exercise: String?

    var body: some View {
        if let record {
            content(record)
                .monospacedDigit()
                .privacySensitive()
                .widgetURL(WidgetLink.exercise(record.exercise).url)
        } else if family == .systemSmall {
            WidgetEmptyView(title: "1RM 기록이 없습니다", systemImage: "trophy", exercise: exercise)
        } else {
            Text("1RM 기록 없음")
        }
    }

    @ViewBuilder
    private func content(_ record: WidgetSnapshot.Record) -> some View {
        switch family {
#if os(iOS)
        case .accessoryInline:
            Text("\(record.exercise) \(record.load)")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text(record.exercise)
                    .font(.headline)
                    .lineLimit(1)
                Text("1RM \(record.load)").lineLimit(1)
                RecordChange(record: record).font(.caption)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
#endif
        default:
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
                RecordChange(record: record).font(.caption.weight(.semibold))
                Text(record.storedDay.localDay(), format: .dateTime.year().month().day())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

/// 직전 기록에서 바뀐 무게.
private struct RecordChange: View {
    let record: WidgetSnapshot.Record

    var body: some View {
        if let change = record.change {
            if change == 0 {
                Text("직전과 같음")
            } else {
                Label(
                    "\(Weight.number(abs(change)))\(record.unit)",
                    systemImage: change > 0 ? "arrow.up" : "arrow.down"
                )
                .accessibilityLabel("직전보다 \(Weight.number(abs(change)))\(record.unit) \(change > 0 ? "늘었습니다" : "줄었습니다")")
            }
        }
    }
}

struct GrowthWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "growth", intent: OneRepMaxWidgetIntent.self, provider: ConfiguredProvider()
        ) { entry in
            GrowthWidgetView(record: entry.snapshot.record(of: entry.configuration.exercise), exercise: entry.configuration.exercise)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("성장 그래프")
        .description("고른 종목의 1RM이 어떻게 늘었는지 그래프로 보여 줍니다.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

private struct GrowthWidgetView: View {
    let record: WidgetSnapshot.Record?
    let exercise: String?

    var body: some View {
        if let record {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
                    Text(record.exercise).font(.headline)
                    Spacer()
                    RecordChange(record: record).font(.caption.weight(.semibold))
                    Text(record.load).font(.title3.weight(.semibold))
                }
                .lineLimit(1)
                if record.points.count > 1 {
                    chart(record)
                } else {
                    Text("무게를 읽을 수 있는 1RM이 두 개 이상 있으면 그래프를 보여 줍니다.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .monospacedDigit()
            .privacySensitive()
            .widgetURL(WidgetLink.exercise(record.exercise).url)
        } else {
            WidgetEmptyView(title: "1RM 기록이 없습니다", systemImage: "trophy", exercise: exercise)
        }
    }

    private func chart(_ record: WidgetSnapshot.Record) -> some View {
        Chart {
            ForEach(record.points.indices, id: \.self) { index in
                let point = record.points[index]
                LineMark(x: .value("달성일", point.storedDay.localDay()), y: .value("1RM", point.value))
                PointMark(x: .value("달성일", point.storedDay.localDay()), y: .value("1RM", point.value))
            }
        }
        .foregroundStyle(.primary)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4))
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("1RM 기록 \(record.points.count)개의 그래프")
    }
}
