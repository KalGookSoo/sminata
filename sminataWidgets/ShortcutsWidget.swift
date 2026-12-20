//

import SwiftUI
import WidgetKit

struct ShortcutsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "shortcuts", provider: SnapshotProvider()) { _ in
            ShortcutsWidgetView()
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("바로가기")
        .description("일정과 1RM을 추가하거나 계산 도구를 바로 엽니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemMedium, .accessoryCircular]
#else
        [.systemMedium]
#endif
    }
}

private struct ShortcutsWidgetView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .systemMedium {
            Grid(horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.medium) {
                GridRow {
                    link("일정 추가", systemImage: "square.and.pencil", to: .addWorkout)
                    link("1RM 추가", systemImage: "trophy", to: .addOneRepMax)
                }
                GridRow {
                    link("퍼센트 계산기", systemImage: "percent", to: .percentage)
                    link("단위 변환", systemImage: "arrow.left.arrow.right", to: .unit)
                }
            }
        } else {
#if os(iOS)
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "square.and.pencil").font(.title2)
            }
            .accessibilityLabel("일정 추가")
            .widgetURL(WidgetLink.addWorkout.url)
#endif
        }
    }

    private func link(_ title: String, systemImage: String, to link: WidgetLink) -> some View {
        Link(destination: link.url) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Image(systemName: systemImage).font(.headline)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(Color(.accent))
            .padding(.horizontal, Spacing.medium)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: Spacing.medium))
        }
    }
}
