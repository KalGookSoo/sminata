//

import SwiftUI

/// 줄 앞에 두는 작은 선택 표시. 평소에는 가는 테두리만, 고르면 강조색을 채우고 체크를 보여 준다.
/// `firstTextBaseline`으로 맞추면 `.headline` 첫 줄의 가운데에 놓인다.
struct SelectionMark: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .headline) private var size: CGFloat = 16

    let isSelected: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.small)
                .strokeBorder(.secondary, lineWidth: 1)
                .opacity(isSelected ? 0 : 1)
            RoundedRectangle(cornerRadius: Radius.small)
                .fill(.tint)
                .opacity(isSelected ? 1 : 0)
            Image(systemName: "checkmark")
                .resizable()
                .scaledToFit()
                .fontWeight(.bold)
                .foregroundStyle(.onAccent)
                .frame(width: size * 0.56)
                .scaleEffect(isSelected || reduceMotion ? 1 : 0.5)
                .opacity(isSelected ? 1 : 0)
        }
        .frame(width: size, height: size)
        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + size * 0.36 }
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isSelected)
        .accessibilityHidden(true)
    }
}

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
        SelectionMark(isSelected: false)
        SelectionMark(isSelected: true)
        SelectionCount(count: 2)
        SelectionCount(count: 12, isCompact: true)
    }
    .padding(Spacing.large)
}
