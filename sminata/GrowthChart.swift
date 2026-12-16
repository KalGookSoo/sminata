//

import Charts
import SwiftUI

/// 달성일에 따른 1RM 변화. 그릴 기록이 하나뿐이면 안내를 보여 준다.
struct GrowthChart: View {
    let growth: Growth

    /// 마지막 눈금이 오른쪽 끝에 가까워도 날짜 이름이 잘리지 않을 만큼의 오른쪽 여백.
    @ScaledMetric(relativeTo: .caption) private var endPadding = 48.0

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if growth.points.count > 1 {
                chart
            } else {
                Text("무게를 읽을 수 있는 1RM이 두 개 이상 있으면 그래프를 보여 줍니다.")
                    .foregroundStyle(.secondary)
            }
            if growth.missingUnitCount > 0 {
                notice("단위가 없어 뺀 기록 \(growth.missingUnitCount)개. 부하에 kg이나 lb를 붙이면 그래프에 나타납니다.")
            }
            if growth.unreadableCount > 0 {
                notice("무게로 읽을 수 없어 뺀 기록 \(growth.unreadableCount)개")
            }
        }
    }

    private var chart: some View {
        Chart {
            ForEach(growth.points.indices, id: \.self) { index in
                let point = growth.points[index]
                LineMark(x: .value("달성일", point.date), y: .value("1RM", point.weight.value))
                    .accessibilityHidden(true)
                PointMark(x: .value("달성일", point.date), y: .value("1RM", point.weight.value))
                    .accessibilityLabel(point.date.formatted(.dateTime.year().month().day()))
                    .accessibilityValue(point.weight.text)
            }
        }
        .foregroundStyle(.primary)
        .chartXScale(range: .plotDimension(endPadding: endPadding))
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxisLabel(growth.points[0].weight.unit.rawValue)
        .frame(minHeight: 200)
    }

    private func notice(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
    }
}
