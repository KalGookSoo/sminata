//

import SwiftUI

/// 입력 중인 칸의 제안을 폼 높이가 바뀌지 않게 띄운다. iPhone에서는 키보드 위에, iPad에서는 칸 옆에 겹쳐 보여 준다.
/// Mac에서는 칸마다 시스템이 제공하는 `textInputSuggestions`를 쓴다.
private struct InputSuggestionPanel: ViewModifier {
    let suggestions: [String]
    let systemImage: String
    let select: (String) -> Void

    func body(content: Content) -> some View {
#if os(macOS)
        content
#else
        content
            .overlayPreferenceValue(SuggestedFieldAnchorKey.self) { anchor in
                floatingSuggestions(at: anchor)
            }
#if os(iOS)
            .toolbar {
                if isPhone, !suggestions.isEmpty {
                    ToolbarItem(placement: .keyboard) {
                        ScrollView(.horizontal) {
                            HStack(spacing: Spacing.medium) {
                                buttons.buttonStyle(.bordered)
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }
            }
#endif
#endif
    }

#if !os(macOS)
    private var isPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }

    /// 입력 중인 칸 바로 옆에 겹쳐 띄우는 제안 목록. `popover`는 떠 있는 동안 다른 칸과 버튼을 누르지 못하게 막아서 쓰지 않는다.
    @ViewBuilder
    private func floatingSuggestions(at anchor: Anchor<CGRect>?) -> some View {
        if !isPhone, let anchor, !suggestions.isEmpty {
            GeometryReader { proxy in
                let frame = proxy[anchor]
                // 아래쪽 칸은 목록이 키보드에 가리지 않도록 칸 위에 띄운다.
                let isBelow = frame.midY < proxy.size.height / 2
                VStack(alignment: .leading, spacing: Spacing.large) {
                    buttons
                }
                .padding(Spacing.large)
                .background(.regularMaterial, in: .rect(cornerRadius: Spacing.large))
                .shadow(radius: Spacing.medium)
                .frame(
                    width: frame.width,
                    height: max(0, (isBelow ? proxy.size.height - frame.maxY : frame.minY) - Spacing.medium),
                    alignment: isBelow ? .topTrailing : .bottomTrailing
                )
                .offset(x: frame.minX, y: isBelow ? frame.maxY + Spacing.medium : 0)
            }
        }
    }

    private var buttons: some View {
        ForEach(suggestions, id: \.self) { suggestion in
            Button(suggestion, systemImage: systemImage) { select(suggestion) }
                .help(suggestion)
        }
    }
#endif
}

#if !os(macOS)
/// 입력 중인 칸의 위치.
private struct SuggestedFieldAnchorKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}
#endif

extension View {
    /// 폼에 붙여, 입력 중인 칸의 제안을 띄운다.
    func inputSuggestionPanel(
        _ suggestions: [String], systemImage: String, select: @escaping (String) -> Void
    ) -> some View {
        modifier(InputSuggestionPanel(suggestions: suggestions, systemImage: systemImage, select: select))
    }

    /// 제안을 받을 칸에 붙인다.
    func suggestsInput(_ suggestions: [String], isFocused: Bool) -> some View {
#if os(macOS)
        textInputSuggestions(suggestions, id: \.self) { suggestion in
            Text(suggestion).textInputCompletion(suggestion)
        }
#else
        anchorPreference(key: SuggestedFieldAnchorKey.self, value: .bounds) { isFocused ? $0 : nil }
#endif
    }
}

/// 부하 칸의 이름. 단위 없이 숫자만 적으면 같은 줄에서 알려 준다.
struct LoadFieldLabel: View {
    let load: String

    var body: some View {
        HStack(spacing: Spacing.medium) {
            Text("부하")
            if Weight.isMissingUnit(load) {
                HStack(spacing: Spacing.small) {
                    Image(systemName: "exclamationmark.triangle")
                        .accessibilityHidden(true)
                    Text("단위 없음")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .help("kg이나 lb를 붙이지 않으면 그래프와 계산에서 빠집니다.")
            }
        }
    }
}
