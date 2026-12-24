//

import SwiftUI
import SwiftData

/// 일정을 마친 날을 바탕으로 얼마나 꾸준히 운동했는지 보여 준다.
struct ConsistencyView: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]

    var body: some View {
        let snapshot = WidgetSnapshot(logs: logs, records: [])
        let trend = WorkoutTrend(logs: logs, today: today, calendar: calendar)
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                summary(snapshot)
                if !logs.isEmpty {
                    WorkoutTrendCard(trend: trend)
                    ExerciseFrequencyCard(trend: trend, today: today)
                }
            }
            .padding(Spacing.large)
        }
        .readableWidth()
        .overlay {
            if logs.isEmpty {
                ContentUnavailableView(
                    "일정이 없습니다",
                    systemImage: "flame",
                    description: Text("일정을 마치면 꾸준함이 쌓입니다.")
                )
            }
        }
    }

    private func summary(_ snapshot: WidgetSnapshot) -> some View {
        let week = snapshot.weekProgress(on: today, calendar: calendar)
        let lastDay = snapshot.lastDoneDay(on: today)
        let tiles = Group {
            StatTile(
                title: "연속 운동",
                systemImage: "flame.fill",
                value: "\(snapshot.weekStreak(on: today, calendar: calendar))주",
                footnote: "하루라도 일정을 마친 주가 이어진 수"
            )
            StatTile(
                title: "이번 주",
                systemImage: "checkmark.circle",
                value: week.total == 0 ? "일정 없음" : "\(week.done) / \(week.total)",
                footnote: "마친 일정 / 전체 일정"
            )
            StatTile(
                title: "마지막 운동",
                systemImage: "clock",
                value: lastDay.map { $0.relativeDay(to: today) } ?? "없음",
                footnote: lastDay.map { $0.localDay().formatted(.dateTime.year().month().day()) } ?? "마친 일정이 없습니다"
            )
        }
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Spacing.large) { tiles }
            VStack(spacing: Spacing.large) { tiles }
        }
    }
}

/// 꾸준함 화면 위쪽의 수치 하나.
private struct StatTile: View {
    let title: String
    let systemImage: String
    let value: String
    let footnote: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            // Label은 아이콘을 강조색으로 칠할 수 있으므로 직접 배치한다.
            HStack(spacing: Spacing.small) {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
                Text(title)
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
            Text(footnote)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}
