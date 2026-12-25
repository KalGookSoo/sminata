//

import SwiftUI

/// 고른 개수를 적은 작은 표시. 원 모양인 상태 표시와 헷갈리지 않게 네모로 둔다.
struct SelectionCount: View {
    let count: Int
    /// 자리가 좁으면 체크를 빼고 두 자리부터는 `9+`로 줄인다.
    var isCompact = false

    var body: some View {
        HStack(spacing: Spacing.small / 2) {
            if !isCompact {
                Image(systemName: "checkmark").imageScale(.small)
            }
            Text(verbatim: isCompact && count > 9 ? "9+" : "\(count)").monospacedDigit()
        }
        .font(.caption2.bold())
        .foregroundStyle(.onAccent)
        .padding(.horizontal, Spacing.small)
        .padding(.vertical, isCompact ? 0 : Spacing.small / 2)
        .background(.tint, in: RoundedRectangle(cornerRadius: Radius.small))
        .fixedSize()
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: Spacing.large) {
        SelectionCount(count: 2)
        SelectionCount(count: 12, isCompact: true)
    }
    .padding(Spacing.large)
}
