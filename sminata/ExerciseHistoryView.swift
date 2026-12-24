//

import SwiftUI
import SwiftData

/// 한 종목을 달마다 며칠 했는지와 마친 일정 전체.
struct ExerciseHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let exercise: String
    /// 모든 종목의 일정. 상세에서 종목을 바꾼 일정도 찾을 수 있게 거르지 않고 받는다.
    let logs: [WorkoutLog]

    @State private var selection: WorkoutLog.ID?
    @State private var isDeleteFailed = false

    var body: some View {
        let performances = WorkoutTrend.performances(of: exercise, in: logs, today: today)
        let trend = WorkoutTrend(logs: performances, today: today, calendar: calendar)
        List(selection: $selection) {
            Section {
                WorkoutTrendChart(periods: trend.periods(by: .month), unit: .month)
                    .padding(.vertical, Spacing.small)
                    .selectionDisabled()
            } header: {
                Text("최근 12개월 동안 운동한 날")
            } footer: {
                Text("흐린 막대는 진행 중인 이번 달입니다.")
            }
            Section("지난 일정") {
                ForEach(performances) { log in
                    PerformanceRow(log: log, today: today)
                }
            }
        }
        .readableWidth()
        .swipesBack()
        .navigationTitle(exercise)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .navigationDestination(item: $selection) { id in
            if let log = logs.first(where: { $0.id == id }) {
                WorkoutDetailView(log: log) { delete(log) }
                    .id(log.id)
            }
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private func delete(_ log: WorkoutLog) {
        selection = nil
        withAnimation {
            do {
                try modelContext.deleteAndSave([log])
            } catch {
                isDeleteFailed = true
            }
        }
    }
}

/// 종목은 화면 제목에 있으므로 날짜를 앞에 적는다.
private struct PerformanceRow: View {
    let log: WorkoutLog
    let today: Date

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    date
                    Spacer()
                    badge
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    date
                    badge
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            WorkoutSummary(load: log.load, reps: log.reps, sets: log.sets, method: log.method)
            let result = log.result.showingCardTitles.trimmingCharacters(in: .whitespacesAndNewlines)
            if !result.isEmpty {
                Text(result)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var date: some View {
        Text(log.date, format: .dateTime.year().month().day().weekday())
            .font(.headline)
            .monospacedDigit()
    }

    private var badge: some View {
        StatusBadge(progress: log.progress(on: today))
    }
}
