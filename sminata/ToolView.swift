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
}

/// 위쪽 탭에서 고른 도구.
struct ToolView: View {
    @Binding var tool: Tool

    var body: some View {
        Group {
            switch tool {
            case .percentage: PercentageCalculatorView()
            case .unit: UnitConverterView()
            }
        }
        .formStyle(.grouped)
        .topTabs("도구", selection: $tool) {
            ForEach(Tool.allCases, id: \.self) { tool in
                Text(tool.title).tag(tool)
            }
        }
        .screenTitle("도구", isCompact: true)
    }
}
