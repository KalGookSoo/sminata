//

import SwiftUI

/// 내 기록 없이도 쓰는 계산.
enum Tool: CaseIterable {
    case percentage
    case unit

    var title: String {
        switch self {
        case .percentage: "퍼센트 계산기"
        case .unit: "단위 변환"
        }
    }

    var systemImage: String {
        switch self {
        case .percentage: "percent"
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
                    case .percentage: PercentageCalculatorView()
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
