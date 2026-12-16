//

import SwiftUI

/// 입력 중인 칸의 제안을 폼 높이가 바뀌지 않게 키보드 위에 한 줄로 띄운다.
/// Mac에서는 칸마다 시스템이 제공하는 `textInputSuggestions`를 쓴다.
private struct InputSuggestionPanel: ViewModifier {
    /// 제안을 받는 칸을 입력하고 있지 않으면 `nil`이다.
    let suggestions: [String]?
    let systemImage: String
    let select: (String) -> Void

    func body(content: Content) -> some View {
#if os(iOS)
        content
            .toolbar {
                // 제안이 없어도 자리를 잡아 둬야 폼이 입력 중인 칸을 이 줄보다 위로 올린다.
                if let suggestions {
                    ToolbarItem(placement: .keyboard) {
                        ScrollView(.horizontal) {
                            HStack(spacing: Spacing.medium) {
                                ForEach(suggestions, id: \.self) { suggestion in
                                    Button(suggestion, systemImage: systemImage) { select(suggestion) }
                                        .buttonStyle(.bordered)
                                        .help(suggestion)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    .sharedBackgroundVisibility(suggestions.isEmpty ? .hidden : .automatic)
                }
            }
#else
        content
#endif
    }
}

extension View {
    /// 폼에 붙여, 입력 중인 칸의 제안을 띄운다.
    func inputSuggestionPanel(
        _ suggestions: [String]?, systemImage: String, select: @escaping (String) -> Void
    ) -> some View {
        modifier(InputSuggestionPanel(suggestions: suggestions, systemImage: systemImage, select: select))
    }

    /// 제안을 받을 칸에 붙인다.
    func suggestsInput(_ suggestions: [String]) -> some View {
#if os(macOS)
        textInputSuggestions(suggestions, id: \.self) { suggestion in
            Text(suggestion).textInputCompletion(suggestion)
        }
#else
        self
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
