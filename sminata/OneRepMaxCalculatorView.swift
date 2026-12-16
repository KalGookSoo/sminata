//

import SwiftUI

/// 무게와 횟수로 1RM을 추정하는 화면. 결과를 저장하지 않는다.
struct OneRepMaxCalculatorView: View {
    @AppStorage(ToolUnitPicker.key) private var unit = Weight.Unit.kg
    @State private var weight = ""
    @State private var reps = ""

    var body: some View {
        Form {
            Section {
                ToolUnitPicker(unit: $unit)
                NumberField(title: "무게", text: $weight, unit: unit.rawValue)
                NumberField(title: "횟수", text: $reps, unit: "회", allowsDecimal: false)
            }
            Section {
                LabeledContent("추정 1RM") {
                    Text(estimate?.text ?? "–")
                        .font(.headline)
                        .monospacedDigit()
                }
            } footer: {
                Text("Epley 공식 `무게 × (1 + 횟수 ÷ 30)`으로 계산한 추정값입니다. 횟수가 많을수록 부정확합니다.")
            }
        }
    }

    private var estimate: Weight? {
        guard let value = Weight.value(from: weight), let reps = Int(reps), reps > 0 else { return nil }
        return Weight(value: value, unit: unit).estimatedOneRepMax(reps: reps)
    }
}

#Preview {
    OneRepMaxCalculatorView()
}
