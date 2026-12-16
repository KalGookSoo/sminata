//

import SwiftUI

/// 최신 1RM의 50%부터 100%까지 5% 간격으로 나타낸 무게. 접어 둔 채로 시작한다.
struct PercentageTable: View {
    static let percentages = Array(stride(from: 100, through: 50, by: -5))

    /// 달성일이 가장 최근인 기록의 부하.
    let load: String

    var body: some View {
        if let weight = Weight(load: load) {
            DisclosureGroup("퍼센트 표") {
                ForEach(Self.percentages, id: \.self) { percentage in
                    LabeledContent("\(percentage)%") {
                        Text(weight.percentage(percentage).text)
                            .foregroundStyle(.primary)
                    }
                    .monospacedDigit()
                }
            }
        } else {
            LabeledContent("퍼센트 표") {
                Text(
                    Weight.isMissingUnit(load)
                        ? "최신 1RM에 kg이나 lb를 붙이면 보여 줍니다."
                        : "최신 1RM을 무게로 읽을 수 없습니다."
                )
            }
        }
    }
}
