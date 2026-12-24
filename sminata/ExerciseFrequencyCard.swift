//

import SwiftUI

/// 고른 기간에 종목마다 운동한 날 수와 마지막으로 한 날.
struct ExerciseFrequencyCard: View {
    /// 펼치기 전에 보여 줄 종목의 수.
    private static let limit = 5

    let trend: WorkoutTrend
    let today: Date

    @State private var range = WorkoutTrend.Range.fourWeeks
    @State private var order = WorkoutTrend.Order.mostFrequent
    @State private var showsAll = false

    var body: some View {
        let frequencies = trend.frequencies(in: range, by: order)
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text("종목별 빈도")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Picker("기간", selection: $range) {
                ForEach(WorkoutTrend.Range.allCases, id: \.self) { range in
                    Text(range.title).tag(range)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Picker("정렬", selection: $order) {
                ForEach(WorkoutTrend.Order.allCases, id: \.self) { order in
                    Text(order.title).tag(order)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if frequencies.isEmpty {
                Text("이 기간에 마친 일정이 없습니다.")
                    .foregroundStyle(.secondary)
                    .padding(.vertical, Spacing.small)
            }
            ForEach(showsAll ? frequencies[...] : frequencies.prefix(Self.limit), id: \.exercise) { frequency in
                row(frequency)
            }
            if frequencies.count > Self.limit {
                Button {
                    showsAll.toggle()
                } label: {
                    Text(showsAll ? "접기" : "모두 보기")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .touchTarget()
                }
                .rowButtonStyle()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func row(_ frequency: WorkoutTrend.Frequency) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(frequency.exercise)
                Text("마지막 \(frequency.lastDay.formatted(.dateTime.year().month().day())), \(frequency.lastDay.storedDay().relativeDay(to: today))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text("\(frequency.dayCount)일")
                .font(.headline)
        }
        .monospacedDigit()
        .padding(.vertical, Spacing.small)
        .accessibilityElement(children: .combine)
    }
}
