//

import SwiftUI
import WidgetKit

nonisolated struct TodayEntry: TimelineEntry {
    let date: Date
    let workouts: [WidgetSnapshot.Workout]
}

nonisolated struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        let day = Date.now.storedDay()
        return TodayEntry(date: .now, workouts: [
            .init(id: UUID(), storedDay: day, exercise: "백스쿼트", load: "60kg", reps: "5", sets: "5", progress: .planned),
            .init(id: UUID(), storedDay: day, exercise: "풀업", load: "맨몸", reps: "8", sets: "3", progress: .planned),
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry(at: .now, in: .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let calendar = Calendar.current
        // 자정이 지나면 앱을 열지 않아도 새 날짜의 일정으로 바뀐다.
        let tomorrow = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: .now)!)
        completion(Timeline(entries: [entry(at: .now, in: snapshot), entry(at: tomorrow, in: snapshot)], policy: .after(tomorrow)))
    }

    private func entry(at date: Date, in snapshot: WidgetSnapshot) -> TodayEntry {
        TodayEntry(date: date, workouts: snapshot.workouts(on: date))
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
                .widgetURL(WidgetLink.today.url)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("오늘 일정")
        .description("오늘 할 운동을 보여 줍니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline]
#else
        [.systemSmall, .systemMedium]
#endif
    }
}

private struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayEntry

    var body: some View {
        switch family {
#if os(iOS)
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
#endif
        case _ where entry.workouts.isEmpty:
            ContentUnavailableView("오늘 일정이 없습니다", systemImage: "calendar")
        case .systemSmall: small
        default: medium
        }
    }

#if os(iOS)
    /// 아직 결과를 기다리는 일정.
    private var remaining: [WidgetSnapshot.Workout] {
        entry.workouts.filter { $0.progress == .planned }
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            if remaining.isEmpty {
                Image(systemName: "checkmark")
                    .font(.title2)
                    .accessibilityLabel("남은 일정이 없습니다")
            } else {
                VStack(spacing: 0) {
                    Text("\(remaining.count)")
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                    Text("남음").font(.caption2)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("남은 일정 \(remaining.count)개")
            }
        }
    }

    @ViewBuilder
    private var rectangular: some View {
        if let next = remaining.first {
            VStack(alignment: .leading, spacing: 0) {
                Text("다음 일정").font(.caption)
                Text(next.exercise)
                    .font(.headline)
                    .lineLimit(1)
                    .privacySensitive()
                Text(next.summary)
                    .lineLimit(1)
                    .monospacedDigit()
                    .privacySensitive()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("오늘 남은 일정이 없습니다")
        }
    }

    @ViewBuilder
    private var inline: some View {
        if let next = remaining.first {
            Text([next.exercise, next.load].filter { !$0.isEmpty }.joined(separator: " "))
                .privacySensitive()
        } else {
            Text("남은 일정 없음")
        }
    }
#endif

    private var header: some View {
        HStack {
            Text("오늘")
            Spacer()
            Text("\(entry.workouts.count)개").monospacedDigit()
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            header
            Spacer(minLength: 0)
            Text(entry.workouts[0].exercise)
                .font(.headline)
                .lineLimit(2)
            if !entry.workouts[0].load.isEmpty {
                Text(entry.workouts[0].load)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(2)
            }
        }
        .privacySensitive()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var medium: some View {
        // 글자 크기에 따라 들어가는 만큼만 보여 준다.
        ViewThatFits(in: .vertical) {
            rows(4)
            rows(3)
            rows(2)
            rows(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func rows(_ limit: Int) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            header
            ForEach(entry.workouts.prefix(limit)) { workout in
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(workout.exercise).font(.headline)
                        if !workout.summary.isEmpty {
                            Text(workout.summary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                    .lineLimit(1)
                    .privacySensitive()
                    Spacer()
                    StatusBadge(progress: workout.progress)
                }
            }
            if entry.workouts.count > limit {
                Text("외 \(entry.workouts.count - limit)개")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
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
