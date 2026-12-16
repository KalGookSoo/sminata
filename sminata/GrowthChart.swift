//

import Charts
import SwiftUI

/// 달성일에 따른 1RM 변화. 그릴 점이 하나뿐이면 안내를 보여 준다.
struct GrowthChart: View {
    let growth: Growth

    @AppStorage("showsEstimatedOneRepMax") private var showsEstimates = true

    private var estimates: [Growth.Point] { showsEstimates ? growth.estimates : [] }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if growth.points.count + estimates.count > 1 {
                if !estimates.isEmpty {
                    legend
                }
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
        if !growth.estimates.isEmpty {
            Toggle(isOn: $showsEstimates) {
                Text("추정 1RM 표시")
                Text("\(Growth.maximumReps)회 이하로 성공한 일정으로 계산합니다.")
            }
        }
    }

    private var legend: some View {
        HStack(spacing: Spacing.large) {
            Label("1RM", systemImage: "circle.fill")
            Label("추정", systemImage: "diamond")
                .foregroundStyle(.secondary)
        }
        .font(.caption)
        .accessibilityHidden(true)
    }

    private var chart: some View {
        Chart {
            ForEach(estimates.indices, id: \.self) { index in
                let point = estimates[index]
                PointMark(x: .value("운동일", point.date), y: .value("추정 1RM", point.weight.value))
                    .symbol(.diamond.strokeBorder(lineWidth: 1.5))
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(point.date.formatted(.dateTime.year().month().day()))
                    .accessibilityValue("추정 \(point.weight.text)")
            }
            ForEach(growth.points.indices, id: \.self) { index in
                let point = growth.points[index]
                LineMark(x: .value("달성일", point.date), y: .value("1RM", point.weight.value))
                    .foregroundStyle(.primary)
                    .accessibilityHidden(true)
                PointMark(x: .value("달성일", point.date), y: .value("1RM", point.weight.value))
                    .foregroundStyle(.primary)
                    .accessibilityLabel(point.date.formatted(.dateTime.year().month().day()))
                    .accessibilityValue(point.weight.text)
            }
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxisLabel((growth.points + estimates)[0].weight.unit.rawValue)
        .frame(minHeight: 200)
    }

    private func notice(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
    }
}
