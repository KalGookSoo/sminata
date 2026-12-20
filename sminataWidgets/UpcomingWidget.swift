//

import SwiftUI
import WidgetKit

struct UpcomingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "upcoming", provider: SnapshotProvider()) { entry in
            UpcomingWidgetView(date: entry.date, days: entry.snapshot.upcoming(after: entry.date))
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("다가오는 일정")
        .description("내일부터 할 운동을 날짜별로 미리 봅니다.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct UpcomingWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let date: Date
    let days: [(storedDay: Date, workouts: [WidgetSnapshot.Workout])]

    var body: some View {
        if let next = days.first {
            Group {
                if family == .systemSmall {
                    small(next)
                } else {
                    // 글자 크기에 따라 들어가는 만큼만 보여 준다.
                    ViewThatFits(in: .vertical) {
                        ForEach([6, 5, 4, 3, 2, 1].filter { $0 <= days.count || $0 == 1 }, id: \.self, content: list)
                    }
                }
            }
            .privacySensitive()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetURL(WidgetLink.day(next.storedDay).url)
        } else {
            WidgetEmptyView(title: "다가오는 일정이 없습니다", systemImage: "calendar")
                .widgetURL(WidgetLink.addWorkout.url)
        }
    }

    private func small(_ day: (storedDay: Date, workouts: [WidgetSnapshot.Workout])) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(day.storedDay.relativeDay(to: date)).font(.title3.weight(.semibold))
            Text(day.storedDay.localDay(), format: .dateTime.month().day().weekday())
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            ForEach(day.workouts.prefix(day.workouts.count > 3 ? 2 : 3)) { workout in
                Text(workout.exercise)
                    .font(.subheadline)
                    .lineLimit(1)
            }
            if day.workouts.count > 3 {
                Text("외 \(day.workouts.count - 2)개")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .monospacedDigit()
    }

    private func list(_ limit: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            ForEach(days.prefix(limit), id: \.storedDay) { day in
                Link(destination: WidgetLink.day(day.storedDay).url) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(day.storedDay.localDay(), format: .dateTime.month().day().weekday())
                            Spacer()
                            Text(day.storedDay.relativeDay(to: date))
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        Text(day.workouts.map(title).joined(separator: ", "))
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(2)
                    }
                }
            }
        }
        .monospacedDigit()
    }

    private func title(_ workout: WidgetSnapshot.Workout) -> String {
        [workout.exercise, workout.load].filter { !$0.isEmpty }.joined(separator: " ")
    }
}
