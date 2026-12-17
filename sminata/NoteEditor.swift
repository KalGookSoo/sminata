//

import SwiftUI

/// 줄바꿈을 입력할 수 있는 여러 줄 입력 칸. 일정의 계획과 결과에 쓴다.
struct NoteEditor: View {
    let title: String
    @Binding var text: String
    let prompt: String

    var body: some View {
        TextEditor(text: $text)
            .font(.body)
            .frame(minHeight: 80)
            .scrollContentBackground(.hidden)
            .accessibilityLabel(title)
            .overlay(alignment: .topLeading) {
                if text.isEmpty {
                    Text(prompt)
                        .foregroundStyle(.tertiary)
                        .padding(Self.textInset)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }

    /// `TextEditor`가 글 둘레에 두는 여백. 예시 글을 입력 위치에 맞춘다.
    private static let textInset: EdgeInsets = {
#if os(macOS)
        EdgeInsets(top: 0, leading: 5, bottom: 0, trailing: 5)
#else
        EdgeInsets(top: 8, leading: 5, bottom: 8, trailing: 5)
#endif
    }()
}
