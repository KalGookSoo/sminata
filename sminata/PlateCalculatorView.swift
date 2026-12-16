//

import SwiftUI

/// 목표 무게에 맞춰 바벨 한쪽에 끼울 원판.
struct PlateLoading: Equatable {
    struct Plate: Equatable {
        let weight: Double
        let count: Int
    }

    /// 무거운 원판부터.
    let plates: [Plate]
    let total: Double
    let remainder: Double

    static func defaultBar(_ unit: Weight.Unit) -> Double {
        switch unit {
        case .kg: 20
        case .lb: 45
        }
    }

    private static func plates(_ unit: Weight.Unit) -> [Double] {
        switch unit {
        case .kg: [25, 20, 15, 10, 5, 2.5, 1.25]
        case .lb: [45, 35, 25, 10, 5, 2.5]
        }
    }

    /// 목표를 넘지 않는 가장 가까운 무게로 맞춘다. 목표가 바벨보다 가벼우면 `nil`이다.
    init?(target: Double, bar: Double, unit: Weight.Unit) {
        guard target >= bar else { return nil }
        // 102.3 - 20 같은 소수 계산의 오차로 원판이 하나 빠지지 않게 한다.
        var side = (target - bar) / 2 + 1e-9
        var plates: [Plate] = []
        for weight in Self.plates(unit) {
            let count = Int(side / weight)
            guard count > 0 else { continue }
            plates.append(Plate(weight: weight, count: count))
            side -= Double(count) * weight
        }
        self.plates = plates
        total = bar + plates.reduce(0) { $0 + $1.weight * Double($1.count) } * 2
        remainder = max(0, target - total)
    }
}

struct PlateCalculatorView: View {
    @AppStorage(ToolUnitPicker.key) private var unit = Weight.Unit.kg
    @State private var target = ""
    /// 고치지 않았으면 단위에 맞는 기본값을 쓴다.
    @State private var customBar: String?

    var body: some View {
        Form {
            Section {
                ToolUnitPicker(unit: $unit)
                NumberField(title: "목표 무게", text: $target, unit: unit.rawValue)
                NumberField(title: "바벨 무게", text: Binding { bar } set: { customBar = $0 }, unit: unit.rawValue)
            }
            if let target = Weight.value(from: target), let bar = Weight.value(from: bar) {
                if let loading = PlateLoading(target: target, bar: bar, unit: unit) {
                    result(loading)
                } else {
                    Section { Text("목표 무게가 바벨보다 가볍습니다.").foregroundStyle(.secondary) }
                }
            }
        }
        .onChange(of: unit) { customBar = nil }
    }

    private var bar: String { customBar ?? Weight.number(PlateLoading.defaultBar(unit)) }

    @ViewBuilder
    private func result(_ loading: PlateLoading) -> some View {
        Section("한쪽에 끼울 원판") {
            if loading.plates.isEmpty {
                Text("원판 없이 바벨만 씁니다.").foregroundStyle(.secondary)
            }
            ForEach(loading.plates, id: \.weight) { plate in
                LabeledContent(text(plate.weight)) {
                    Text("\(plate.count)개")
                }
                .monospacedDigit()
            }
        }
        Section {
            LabeledContent("전체 무게") {
                Text(text(loading.total)).font(.headline)
            }
            if loading.remainder > 0.001 {
                LabeledContent("남는 무게", value: text(loading.remainder))
            }
        } footer: {
            if loading.remainder > 0.001 {
                Text("정확히 맞출 수 없어 목표를 넘지 않는 가장 가까운 무게를 보여 줍니다.")
            }
        }
        .monospacedDigit()
    }

    /// 1.25kg 원판이 1.3kg으로 보이지 않도록 소수 둘째 자리까지 보여 준다.
    private func text(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)).grouping(.never)) + unit.rawValue
    }
}

#Preview {
    PlateCalculatorView()
}
