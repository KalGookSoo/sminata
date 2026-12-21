//

import SwiftUI

/// 운동 방식이나 프로그램 정보처럼 짧은 속성을 묶어 보여 주는 칩.
private struct ChipStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.caption.weight(.medium))
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(.fill.secondary, in: Capsule())
    }
}

extension View {
    func chipStyle() -> some View {
        modifier(ChipStyle())
    }
}

extension ShapeStyle where Self == BackgroundStyle {
    /// 강조색 위의 글자와 아이콘. 강조색은 다크 모드에서 밝아지므로 흰색 대신 배경색을 쓴다.
    static var onAccent: BackgroundStyle { .background }
}
