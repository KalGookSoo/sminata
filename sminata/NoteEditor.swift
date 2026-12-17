//

import SwiftUI

/// 줄바꿈을 입력할 수 있는 여러 줄 입력 칸. 일정의 계획과 결과에 쓴다.
struct NoteEditor: View {
    let title: String
    @Binding var text: String

    var body: some View {
        TextEditor(text: $text)
            .frame(minHeight: 80)
            .scrollContentBackground(.hidden)
            .accessibilityLabel(title)
    }
}
