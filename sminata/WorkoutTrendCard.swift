//

import Charts
import SwiftUI

/// 주나 달마다 운동한 날 수와, 이번 주나 이번 달을 지난 기간과 비교한 글.
struct WorkoutTrendCard: View {
    let trend: WorkoutTrend

    @State private var unit = WorkoutTrend.Unit.week

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text("운동 추이")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Picker("기간 단위", selection: $unit) {
                ForEach(WorkoutTrend.Unit.allCases, id: \.self) { unit in
                    Text(unit.title).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Text(explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            WorkoutTrendChart(periods: trend.periods(by: unit), unit: unit)
                .padding(.vertical, Spacing.small)
            if let comparison {
                Text(comparison)
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var explanation: String {
        switch unit {
        case .week: "최근 12주 동안 주마다 운동한 날 수입니다. 흐린 막대는 진행 중인 이번 주입니다."
        case .month: "최근 12개월 동안 달마다 운동한 날 수입니다. 흐린 막대는 진행 중인 이번 달입니다."
        }
    }

    private var comparison: String? {
        switch unit {
        case .week:
            trend.weekComparison.map {
                "이번 주 \($0.dayCount)일, 최근 \($0.weekCount)주 같은 요일까지 평균 \($0.average.formatted(.number.precision(.fractionLength(1))))일"
            }
        case .month:
            trend.monthComparison.map {
                "이번 달 \($0.dayCount)일, 지난달 같은 날짜까지 \($0.previousDayCount)일"
            }
        }
    }
}

/// 주나 달마다 운동한 날 수. 마지막 막대는 진행 중인 기간이라 흐리게 칠한다.
struct WorkoutTrendChart: View {
    let periods: [WorkoutTrend.Period]
    let unit: WorkoutTrend.Unit

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let labels = periods.map { axisLabel($0.start) }
        // 이름이 겹치지 않도록 진행 중인 기간부터 거꾸로 건너뛰며 적는다.
        let step = dynamicTypeSize.isAccessibilitySize ? 6 : 3
        return Chart {
            ForEach(periods.indices, id: \.self) { index in
                let isCurrent = index == periods.count - 1
                BarMark(x: .value("기간", labels[index]), y: .value("운동한 날", periods[index].dayCount))
                    // 투명하게 하면 뒤의 눈금선이 비치므로 흐린 색을 따로 쓴다.
                    .foregroundStyle(isCurrent ? Color.chartBarCurrent : Color.chartBar)
                    .accessibilityLabel(accessibilityLabel(periods[index].start, isCurrent: isCurrent))
                    .accessibilityValue("\(periods[index].dayCount)일")
            }
        }
        .chartXAxis {
            // iOS는 `values`에서 뺀 이름도 적으므로 적을 이름을 여기에서 고른다.
            AxisMarks(values: labels) { value in
                if (labels.count - 1 - value.index).isMultiple(of: step) {
                    AxisValueLabel()
                }
            }
        }
        // 운동한 날이 적어도 눈금이 정수가 되도록 일주일보다 좁히지 않는다.
        .chartYScale(domain: 0...max(7, periods.map(\.dayCount).max()!))
        .chartYAxisLabel("일")
        // 글자가 커도 눈금의 숫자가 겹치지 않을 만큼 높인다.
        .frame(minHeight: dynamicTypeSize.isAccessibilitySize ? 400 : 200)
    }

    private func axisLabel(_ start: Date) -> String {
        switch unit {
        case .week: start.formatted(.dateTime.month(.defaultDigits).day())
        case .month: start.formatted(.dateTime.month())
        }
    }

    private func accessibilityLabel(_ start: Date, isCurrent: Bool) -> String {
        switch unit {
        case .week: isCurrent ? "이번 주" : "\(start.formatted(.dateTime.month().day()))에 시작한 주"
        case .month: isCurrent ? "이번 달" : start.formatted(.dateTime.year().month())
        }
    }
}
