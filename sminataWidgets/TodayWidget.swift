//

import AppIntents
import SwiftUI
import WidgetKit

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: SnapshotProvider()) { entry in
            TodayWidgetView(entry: entry)
                .widgetURL(WidgetLink.today.url)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("오늘 일정")
        .description("오늘 할 운동을 보고 성공 여부를 바로 기록합니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline]
#else
        [.systemSmall, .systemMedium, .systemLarge]
#endif
    }
}

private struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapshotEntry

    private var workouts: [WidgetSnapshot.Workout] { entry.snapshot.workouts(on: entry.date) }

    /// 아직 결과를 기다리는 일정.
    private var remaining: [WidgetSnapshot.Workout] { workouts.filter { $0.progress == .planned } }

    var body: some View {
        switch family {
#if os(iOS)
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
#endif
        case _ where workouts.isEmpty:
            ContentUnavailableView("오늘 일정이 없습니다", systemImage: "calendar")
        case .systemSmall: small
        case .systemLarge: list(limits: [8, 7, 6, 5, 4, 3, 2, 1])
        default: list(limits: [3, 2, 1])
        }
    }

#if os(iOS)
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

    /// - Parameter hiddenCount: 자리가 모자라 보여 주지 못한 일정의 수.
    private func header(hiddenCount: Int = 0) -> some View {
        HStack {
            Text("오늘")
            if hiddenCount > 0 {
                Text("외 \(hiddenCount)개")
                    .fontWeight(.regular)
                    .monospacedDigit()
            }
            Spacer()
            Text("\(workouts.count - remaining.count)/\(workouts.count)")
                .monospacedDigit()
                .accessibilityLabel("일정 \(workouts.count)개 중 \(workouts.count - remaining.count)개 마침")
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            header()
            Spacer(minLength: 0)
            if let next = remaining.first {
                Text("다음")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(next.exercise)
                    .font(.headline)
                    .lineLimit(2)
                Text(next.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(2)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title)
                    .accessibilityHidden(true)
                Text("오늘 일정을 모두 마쳤습니다").font(.headline)
            }
        }
        .privacySensitive()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// 글자 크기에 따라 들어가는 만큼만 보여 준다.
    private func list(limits: [Int]) -> some View {
        ViewThatFits(in: .vertical) {
            ForEach(limits, id: \.self, content: rows)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func rows(_ limit: Int) -> some View {
        // 자리가 모자라면 마친 일정보다 남은 일정을 먼저 보여 준다.
        let shown = workouts.count > limit ? Array((remaining + workouts.filter { $0.progress != .planned }).prefix(limit)) : workouts
        return VStack(alignment: .leading, spacing: Spacing.medium) {
            header(hiddenCount: workouts.count - shown.count)
            ForEach(shown) { workout in
                HStack(spacing: Spacing.medium) {
                    Link(destination: WidgetLink.workout(workout.id).url) {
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
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .privacySensitive()
                    if workout.progress == .planned, #available(anyAppleOS 27.0, *) {
                        recordButton(workout, isSuccess: true)
                        recordButton(workout, isSuccess: false)
                    } else {
                        StatusBadge(progress: workout.progress)
                    }
                }
            }
        }
    }

    /// 이전 시스템에서는 위젯의 버튼이 앱 프로세스에서 실행되지 않아 기록할 수 없다.
    @available(anyAppleOS 27.0, *)
    private func recordButton(_ workout: WidgetSnapshot.Workout, isSuccess: Bool) -> some View {
        let progress: WorkoutProgress = isSuccess ? .success : .failure
        return Button(intent: RecordWorkoutIntent(workoutID: workout.id, isSuccess: isSuccess)) {
            Image(systemName: progress.systemImage)
                .font(.caption.weight(.semibold))
                .frame(minWidth: Spacing.large, minHeight: Spacing.large)
        }
        .buttonBorderShape(.circle)
        .tint(Color(.accent))
        .accessibilityLabel("\(workout.exercise) \(progress.title)")
    }
}
