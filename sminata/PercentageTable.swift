//

import SwiftUI

/// 최신 1RM의 퍼센트별 무게. 접어 둔 채로 시작한다.
struct PercentageTable: View {
    /// 달성일이 가장 최근인 기록의 부하.
    let load: String

    @AppStorage(WeightRoundingPicker.key) private var rounding = Weight.Rounding.nearest

    var body: some View {
        if let weight = Weight(load: load) {
            DisclosureGroup("퍼센트 표") {
                WeightRoundingPicker(rounding: $rounding)
                PercentageRows(weight: weight, rounding: rounding)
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

/// 1RM의 100%부터 50%까지 5% 간격으로 나타낸 무게.
struct PercentageRows: View {
    static let percentages = Array(stride(from: 100, through: 50, by: -5))

    let weight: Weight
    let rounding: Weight.Rounding

    var body: some View {
        ForEach(Self.percentages, id: \.self) { percentage in
            LabeledContent("\(percentage)%") {
                Text(weight.percentage(percentage).rounded(rounding).text)
                    .foregroundStyle(.primary)
            }
            .monospacedDigit()
        }
    }
}

/// 퍼센트로 계산한 무게를 소수 첫째 자리로 맞추는 방법. 고른 값을 기억한다.
struct WeightRoundingPicker: View {
    static let key = "weightRounding"

    @Binding var rounding: Weight.Rounding

    var body: some View {
        Picker("소수 첫째 자리로", selection: $rounding) {
            ForEach(Weight.Rounding.allCases, id: \.self) { rounding in
                Text(rounding.title).tag(rounding)
            }
        }
    }
}
