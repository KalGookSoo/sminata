//

import SwiftUI

/// Mac에서 시트와 설정 창의 기본 크기.
enum SheetSize {
    static let width: CGFloat = 420
    static let height: CGFloat = 520
}

/// 화면 위쪽에 붙여 같은 화면 안에서 보기를 바꾸는 탭.
private struct TopTabs<Selection: Hashable, Tabs: View>: ViewModifier {
    let title: String
    @Binding var selection: Selection
    @ViewBuilder let tabs: Tabs

    func body(content: Content) -> some View {
#if os(macOS)
        // 목록 위에 겹치면 첫 머리글이 겹친 만큼 늘어나므로 따로 쌓는다.
        VStack(spacing: 0) {
            picker.padding(.top, Spacing.medium)
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
#else
        content.safeAreaBar(edge: .top) { picker }
#endif
    }

    private var picker: some View {
        Picker(title, selection: $selection) { tabs }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: 400)
            .padding(.horizontal, Spacing.large)
            .padding(.bottom, Spacing.medium)
    }
}

/// 넓은 화면에서 목록과 폼의 줄이 지나치게 길어지지 않도록 양쪽에 여백을 둔다.
private struct ReadableWidth: ViewModifier {
    private static let maximum: CGFloat = 760

#if !os(macOS)
    @State private var width: CGFloat = 0
#endif

    func body(content: Content) -> some View {
#if os(macOS)
        // Mac의 목록은 스크롤 여백을 따르지 않는다.
        content
            .frame(maxWidth: Self.maximum)
            .frame(maxWidth: .infinity)
#else
        content
            .contentMargins(.horizontal, width > Self.maximum ? (width - Self.maximum) / 2 : nil, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
#endif
    }
}

/// 탭의 첫 화면 제목. 넓은 화면에서는 가운데에 모은 내용과 어긋나므로 크게 적지 않는다.
private struct ScreenTitle: ViewModifier {
    let title: String
    let isCompact: Bool

#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif

    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
#if os(iOS)
            .navigationBarTitleDisplayMode(isCompact || horizontalSizeClass != .compact ? .inline : .automatic)
#endif
    }
}

extension View {
    func screenTitle(_ title: String, isCompact: Bool = false) -> some View {
        modifier(ScreenTitle(title: title, isCompact: isCompact))
    }

    func topTabs<Selection: Hashable>(
        _ title: String, selection: Binding<Selection>, @ViewBuilder tabs: () -> some View
    ) -> some View {
        modifier(TopTabs(title: title, selection: selection, tabs: tabs))
    }

    /// 작은 아이콘도 쉽게 누르도록 버튼의 라벨에 붙여 누르는 영역을 44×44pt 이상으로 넓힌다.
    func touchTarget() -> some View {
        frame(minWidth: 44, minHeight: 44).contentShape(.rect)
    }

    /// 여백이 시트까지 전달되어 폼이 좁아지지 않도록 `sheet`보다 먼저 붙인다.
    func readableWidth() -> some View {
        modifier(ReadableWidth())
    }
}
