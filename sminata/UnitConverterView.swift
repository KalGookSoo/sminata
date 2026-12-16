//

import SwiftUI

/// kg과 lb 중 한쪽에 입력하면 다른 쪽을 보여 주는 화면.
struct UnitConverterView: View {
    @State private var input = ""
    /// 마지막에 입력한 쪽.
    @State private var unit = Weight.Unit.kg

    var body: some View {
        Form {
            Section {
                field(.kg)
                field(.lb)
            } footer: {
                Text("1lb는 0.45359237kg입니다. 소수 첫째 자리까지 보여 줍니다.")
            }
        }
    }

    private func field(_ field: Weight.Unit) -> some View {
        NumberField(
            title: field == .kg ? "킬로그램" : "파운드",
            text: Binding { text(in: field) } set: { text in
                // 포커스만 옮겨도 같은 값으로 불릴 수 있으므로, 실제로 고쳤을 때만 입력한 쪽을 바꾼다.
                if text == self.text(in: field) { return }
                input = text
                unit = field
            },
            unit: field.rawValue
        )
    }

    private func text(in field: Weight.Unit) -> String {
        if field == unit { return input }
        guard let value = Weight.value(from: input) else { return "" }
        return Weight.number(Weight(value: value, unit: unit).converted(to: field).value)
    }
}

#Preview {
    UnitConverterView()
}
