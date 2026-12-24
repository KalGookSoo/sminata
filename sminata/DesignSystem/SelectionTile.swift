//

import SwiftUI

/// 앱 아이콘의 원소 칸을 닮은 타일. 평소에는 이름의 첫 글자를, 고르면 강조색을 채우고 체크를 보여 준다.
struct SelectionTile: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .headline) private var size: CGFloat = 32

    let name: String
    let isSelected: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.medium)
                .fill(.tint.opacity(isSelected ? 1 : TintedFill.normal))
            Text(name.prefix(1))
                .font(.headline)
                .foregroundStyle(.tint)
                .opacity(isSelected ? 0 : 1)
            Image(systemName: "checkmark")
                .font(.headline)
                .foregroundStyle(.onAccent)
                .scaleEffect(isSelected || reduceMotion ? 1 : 0.5)
                .opacity(isSelected ? 1 : 0)
        }
        .frame(width: size, height: size)
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isSelected)
        .accessibilityHidden(true)
    }
}

/// 고른 개수를 적은 작은 타일. 원 모양인 상태 표시와 헷갈리지 않게 네모로 둔다.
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
        SelectionTile(name: "백스쿼트", isSelected: false)
        SelectionTile(name: "백스쿼트", isSelected: true)
        SelectionCount(count: 2)
        SelectionCount(count: 12, isCompact: true)
    }
    .padding(Spacing.large)
}
