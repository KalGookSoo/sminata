//

import SwiftUI

/// 강조색을 옅게 채울 때의 진하기. 고른 줄(`row`) 위의 배지와 버튼은 `isOnTint`로 글자색을 진하게 해 4.5:1 이상으로 읽히게 한다.
enum TintedFill {
    static let row = 0.22
    static let normal = 0.1
    static let active = 0.2
}

/// 상태 배지와 크기와 글자가 같은 캡슐 버튼. 상태색 대신 강조색을 채워 누를 수 있는 것으로 구분한다.
struct CapsuleButtonStyle: ButtonStyle {
    enum Kind {
        case normal
        case prominent
        case destructive
    }

    var kind = Kind.normal

    func makeBody(configuration: Configuration) -> some View {
        CapsuleButton(configuration: configuration, kind: kind)
    }
}

private struct CapsuleButton: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isOnTint) private var isOnTint
    @State private var isHovered = false

    let configuration: ButtonStyleConfiguration
    let kind: CapsuleButtonStyle.Kind

    var body: some View {
        let isActive = isHovered || configuration.isPressed
        configuration.label
            .font(.caption.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(fill.opacity(kind == .prominent ? 1 : isActive ? TintedFill.active : TintedFill.normal), in: Capsule())
            .brightness(kind == .prominent && isActive ? -0.08 : 0)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
            .touchTarget()
            .onHover { isHovered = $0 }
            .animation(reduceMotion ? nil : .snappy(duration: 0.15), value: isActive)
    }

    private var foreground: AnyShapeStyle {
        switch kind {
        case .normal: isOnTint ? AnyShapeStyle(Color.accentColor.strengthened) : AnyShapeStyle(.tint)
        case .prominent: AnyShapeStyle(.onAccent)
        // 옅은 빨강 위에서 시스템 빨강은 대비가 모자라므로 글자색을 섞는다.
        case .destructive: AnyShapeStyle(Color.red.strengthened)
        }
    }

    private var fill: AnyShapeStyle {
        kind == .destructive ? AnyShapeStyle(.red) : AnyShapeStyle(.tint)
    }
}

extension ButtonStyle where Self == CapsuleButtonStyle {
    static func capsule(_ kind: CapsuleButtonStyle.Kind = .normal) -> CapsuleButtonStyle {
        CapsuleButtonStyle(kind: kind)
    }
}

private struct CheckingBarStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            // 유리 효과는 뒤에 있는 줄의 글자가 비치고 Mac에서 버튼의 글자가 흐려져 쓰지 않는다.
            .background {
                RoundedRectangle(cornerRadius: Radius.large * 2)
                    .fill(.regularMaterial)
                    .stroke(.separator)
                    .shadow(color: .black.opacity(0.25), radius: Spacing.medium, y: Spacing.small / 2)
            }
            .padding(.horizontal, Spacing.large)
            .padding(.bottom, Spacing.medium)
    }
}

private struct CheckingBarMargin: ViewModifier {
    @ScaledMetric(relativeTo: .subheadline) private var height: CGFloat = 64

    func body(content: Content) -> some View {
#if os(macOS)
        // Mac의 목록은 스크롤 여백을 따르지 않는다.
        content.safeAreaPadding(.bottom, height)
#else
        content.contentMargins(.bottom, height, for: .scrollContent)
#endif
    }
}

extension View {
    /// 화면 아래에 떠 있는 막대. 자리를 차지하지 않도록 `overlay`에 둔다.
    func checkingBarStyle() -> some View {
        modifier(CheckingBarStyle())
    }

    /// 끝까지 스크롤하면 마지막 줄이 막대 위로 올라오게 한다. 막대가 나타날 때 밀리지 않도록 늘 같은 여백을 둔다.
    func checkingBarMargin() -> some View {
        modifier(CheckingBarMargin())
    }
}

#Preview {
    HStack {
        Button("상세") {}.buttonStyle(.capsule())
        Button("내보내기", systemImage: "square.and.arrow.up") {}.buttonStyle(.capsule(.prominent))
        Button("삭제", systemImage: "trash") {}.buttonStyle(.capsule(.destructive))
    }
    .padding(Spacing.large)
}
