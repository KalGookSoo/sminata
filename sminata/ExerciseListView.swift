//

import SwiftUI
import SwiftData

/// 종목마다 운동한 날 수와 마지막으로 한 날. 종목을 고르면 지난 일정을 보여 준다.
struct ExerciseListView: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]

    @State private var selection: String?
    @State private var range = WorkoutTrend.Range.fourWeeks
    @State private var order = WorkoutTrend.Order.mostFrequent

    var body: some View {
        let trend = WorkoutTrend(logs: logs, today: today, calendar: calendar)
        let exercises = trend.frequencies(in: .all, by: order).map(\.exercise)
        let frequencies = trend.frequencies(in: range, by: order)
        List(selection: $selection) {
            if !exercises.isEmpty {
                // 머리글에 두면 VoiceOver로 기간을 고를 수 없으므로 따로 한 줄을 쓴다.
                Section {
                    Picker("기간", selection: $range) {
                        ForEach(WorkoutTrend.Range.allCases, id: \.self) { range in
                            Text(range.title).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .selectionDisabled()
                }
                Section {
                    ForEach(frequencies, id: \.exercise) { frequency in
                        ExerciseFrequencyRow(frequency: frequency, today: today)
                    }
                    if frequencies.isEmpty {
                        Text("이 기간에 마친 일정이 없습니다.")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
#if os(iOS)
        .listSectionSpacing(.compact)
        .contentMargins(.top, Spacing.medium, for: .scrollContent)
#endif
        .readableWidth()
        .navigationDestination(item: $selection) { exercise in
            ExerciseHistoryView(exercise: exercise, logs: logs)
                .id(exercise)
        }
        .overlay {
            if exercises.isEmpty {
                ContentUnavailableView(
                    "마친 일정이 없습니다",
                    systemImage: "dumbbell",
                    description: Text("일정을 마치면 종목마다 며칠 했는지 보여 줍니다.")
                )
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("정렬", systemImage: "arrow.up.arrow.down") {
                    Picker("정렬", selection: $order) {
                        ForEach(WorkoutTrend.Order.allCases, id: \.self) { order in
                            Text(order.title).tag(order)
                        }
                    }
                    .pickerStyle(.inline)
                }
                .help("정렬")
                .disabled(exercises.isEmpty)
            }
        }
        // 마지막 일정을 삭제하거나 종목을 바꿔 묶음이 사라지면 목록으로 돌아간다.
        .onChange(of: exercises) {
            if let selection, !exercises.contains(selection) {
                self.selection = nil
            }
        }
    }
}

private struct ExerciseFrequencyRow: View {
    let frequency: WorkoutTrend.Frequency
    let today: Date

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(frequency.exercise)
                    .font(.headline)
                Text("마지막 \(frequency.lastDay.formatted(.dateTime.year().month().day())), \(frequency.lastDay.storedDay().relativeDay(to: today))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text("\(frequency.dayCount)일")
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}
