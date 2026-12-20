//

import AppIntents
import SwiftUI
import WidgetKit

nonisolated extension Weight.Rounding: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "소수 첫째 자리로"
    static let caseDisplayRepresentations: [Weight.Rounding: DisplayRepresentation] = [
        .nearest: "반올림",
        .up: "올림",
        .down: "버림",
    ]
}

struct PercentageWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "퍼센트 무게"
    static let description = IntentDescription("기준이 되는 종목을 고릅니다.")

    @Parameter(title: "종목", description: "비워 두면 가장 최근에 달성한 종목을 보여 줍니다.", optionsProvider: ExerciseOptionsProvider())
    var exercise: String?

    @Parameter(title: "소수 첫째 자리로", default: .nearest)
    var rounding: Weight.Rounding
}

struct PercentageWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "percentage", intent: PercentageWidgetIntent.self, provider: ConfiguredProvider()
        ) { entry in
            PercentageWidgetView(
                record: entry.snapshot.record(of: entry.configuration.exercise),
                exercise: entry.configuration.exercise,
                rounding: entry.configuration.rounding
            )
            .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("퍼센트 무게")
        .description("최신 1RM의 퍼센트별 무게를 계산 없이 확인합니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular]
#else
        [.systemSmall, .systemMedium, .systemLarge]
#endif
    }
}

private struct PercentageWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let record: WidgetSnapshot.Record?
    let exercise: String?
    let rounding: Weight.Rounding

    var body: some View {
        if let record {
            Group {
                if let weight = Weight(load: record.load) {
                    content(record, weight)
                } else {
                    WidgetEmptyView(title: "최신 1RM을 무게로 읽을 수 없습니다", systemImage: "percent", exercise: record.exercise)
                }
            }
            .monospacedDigit()
            .privacySensitive()
            .widgetURL(WidgetLink.exercise(record.exercise).url)
        } else if family.isAccessoryRectangular {
            Text("1RM 기록 없음")
        } else {
            WidgetEmptyView(title: "1RM 기록이 없습니다", systemImage: "percent", exercise: exercise)
        }
    }

    @ViewBuilder
    private func content(_ record: WidgetSnapshot.Record, _ weight: Weight) -> some View {
        switch family {
        case _ where family.isAccessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text(record.exercise)
                    .font(.headline)
                    .lineLimit(1)
                rows([90, 80, 70], of: weight, font: .caption)
            }
        case .systemSmall:
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(record.exercise)
                    .font(.headline)
                    .lineLimit(1)
                Spacer(minLength: 0)
                rows([90, 80, 70, 60], of: weight, font: .subheadline)
            }
        case .systemMedium:
            VStack(alignment: .leading, spacing: Spacing.medium) {
                header(record)
                Spacer(minLength: 0)
                HStack(spacing: Spacing.extraLarge) {
                    VStack(spacing: Spacing.small) { rows([95, 90, 85, 80], of: weight, font: .subheadline) }
                    VStack(spacing: Spacing.small) { rows([75, 70, 65, 60], of: weight, font: .subheadline) }
                }
            }
        default:
            VStack(alignment: .leading, spacing: Spacing.small) {
                header(record)
                ForEach(Array(stride(from: 100, through: 50, by: -5)), id: \.self) { percentage in
                    Spacer(minLength: 0)
                    row(percentage, of: weight)
                }
            }
        }
    }

    private func header(_ record: WidgetSnapshot.Record) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(record.exercise).font(.headline)
            Spacer()
            Text("1RM \(record.load)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
    }

    private func rows(_ percentages: [Int], of weight: Weight, font: Font) -> some View {
        ForEach(percentages, id: \.self) { row($0, of: weight).font(font) }
    }

    private func row(_ percentage: Int, of weight: Weight) -> some View {
        HStack {
            Text("\(percentage)%").foregroundStyle(.secondary)
            Spacer()
            Text(weight.percentage(percentage).rounded(rounding).text).fontWeight(.semibold)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }
}
