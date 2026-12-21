//

import SwiftUI

/// 폼과 목록 안에서 동작을 실행하는 줄. Mac의 폼은 버튼을 글자 길이만큼의 회색 버튼으로 그리므로,
/// iPhone과 iPad처럼 강조색 글자로 줄 전체를 누르게 한다.
private struct RowButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

extension View {
    /// 폼과 목록의 줄에 놓인 버튼, 링크, 공유 링크에 붙인다. iPhone과 iPad는 시스템 모양을 그대로 쓴다.
    func rowButtonStyle() -> some View {
#if os(macOS)
        buttonStyle(RowButtonStyle())
#else
        self
#endif
    }
}
