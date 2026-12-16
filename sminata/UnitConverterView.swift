//

import SwiftUI

/// kg과 lb 눈금을 맞댄 자로 단위를 바꾸는 화면. 자를 밀거나 숫자를 눌러 입력한다.
struct UnitConverterView: View {
    /// 마지막에 바꾼 쪽의 단위로 된 값.
    @State private var weight = Weight(value: 100, unit: .kg)
    @State private var draft = ""
    @FocusState private var focus: Weight.Unit?

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.large) {
                VStack(spacing: Spacing.medium) {
                    readout(.kg)
                    WeightRuler(weight: $weight)
                    readout(.lb)
                }
                .cardStyle()
                Text("눈금을 좌우로 밀거나 숫자를 눌러 입력하세요.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(Spacing.large)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.immediately)
        .onChange(of: focus) { draft = "" }
        .onChange(of: weight) { _, weight in
            // 입력하던 중에 자를 밀면 입력을 끝낸다.
            if focus != nil, weight != typed { focus = nil }
        }
    }

    /// 입력하고 있는 값.
    private var typed: Weight? {
        guard let focus, let value = Weight.value(from: draft) else { return nil }
        return Weight(value: value, unit: focus)
    }

    /// 누르면 지금 값을 흐리게 남긴 채 새로 입력받는다.
    private func readout(_ unit: Weight.Unit) -> some View {
        let number = Weight.number(weight.converted(to: unit).value)
        return HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            TextField(
                unit == .kg ? "킬로그램" : "파운드",
                text: Binding { focus == unit ? draft : number } set: { text in
                    guard focus == unit else { return }
                    draft = text
                    if let typed { weight = typed }
                },
                prompt: Text(number)
            )
            .labelsHidden()
            .textFieldStyle(.plain)
            .focused($focus, equals: unit)
            .font(.largeTitle.bold())
            .fixedSize()
#if os(iOS)
            .keyboardType(.decimalPad)
#endif
            Text(unit.rawValue)
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .onTapGesture { focus = unit }
    }
}

#Preview {
    UnitConverterView()
}
