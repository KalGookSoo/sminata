//

import SwiftUI

/// 내 기록 없이도 쓰는 계산.
enum Tool: CaseIterable {
    case oneRepMax
    case plates
    case unit

    var title: String {
        switch self {
        case .oneRepMax: "1RM 계산기"
        case .plates: "원판 계산기"
        case .unit: "단위 변환"
        }
    }

    var systemImage: String {
        switch self {
        case .oneRepMax: "trophy"
        case .plates: "circle.circle"
        case .unit: "arrow.left.arrow.right"
        }
    }
}

struct ToolListView: View {
    @Binding var selection: Tool?

    var body: some View {
        List(Tool.allCases, id: \.self, selection: $selection) { tool in
            Label(tool.title, systemImage: tool.systemImage)
        }
        .navigationTitle("도구")
    }
}

/// 목록에서 선택한 도구. 선택한 도구가 없으면 안내를 보여 준다.
struct ToolSelectionView: View {
    let selection: Tool?

    var body: some View {
        if let selection {
            NavigationStack {
                Group {
                    switch selection {
                    case .oneRepMax: OneRepMaxCalculatorView()
                    case .plates: PlateCalculatorView()
                    case .unit: UnitConverterView()
                    }
                }
                .formStyle(.grouped)
                .navigationTitle(selection.title)
#if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
#endif
            }
            .id(selection)
        } else {
            ContentUnavailableView("도구를 선택하세요", systemImage: "function")
        }
    }
}

/// 도구에서 함께 쓰는 단위. 고른 값을 기억한다.
struct ToolUnitPicker: View {
    static let key = "toolUnit"

    @Binding var unit: Weight.Unit

    var body: some View {
        Picker("단위", selection: $unit) {
            ForEach(Weight.Unit.allCases, id: \.self) { unit in
                Text(unit.rawValue).tag(unit)
            }
        }
        .pickerStyle(.segmented)
    }
}

/// 숫자만 입력하는 칸.
struct NumberField: View {
    let title: String
    @Binding var text: String
    let unit: String
    var allowsDecimal = true

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: Spacing.small) {
                TextField(title, text: $text, prompt: Text("0"))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
#if os(iOS)
                    .keyboardType(allowsDecimal ? .decimalPad : .numberPad)
#endif
                Text(unit).foregroundStyle(.secondary)
            }
            .monospacedDigit()
        }
    }
}
