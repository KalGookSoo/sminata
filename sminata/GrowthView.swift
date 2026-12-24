//

import SwiftUI

/// 성장 화면에서 위쪽 탭으로 고르는 보기.
enum GrowthTab: CaseIterable {
    case consistency
    case exercise
    case oneRepMax

    var title: String {
        switch self {
        case .consistency: "꾸준함"
        case .exercise: "종목"
        case .oneRepMax: "1RM"
        }
    }
}

/// 위쪽 탭에서 고른 성장 보기.
struct GrowthView: View {
    @Binding var tab: GrowthTab
    @Binding var selection: String?
    @Binding var isAdding: Bool

    var body: some View {
        Group {
            switch tab {
            case .consistency: ConsistencyView()
            case .exercise: ExerciseListView()
            case .oneRepMax: OneRepMaxListView(selection: $selection, isAdding: $isAdding)
            }
        }
        .topTabs("성장", selection: $tab) {
            ForEach(GrowthTab.allCases, id: \.self) { tab in
                Text(tab.title).tag(tab)
            }
        }
        .screenTitle("성장", isCompact: true)
    }
}
