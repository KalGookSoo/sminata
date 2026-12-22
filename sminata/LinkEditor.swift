//

import SwiftUI

/// 계획이나 결과에 붙일 링크를 제목과 주소로 나눠 입력하는 줄들.
struct LinkEditor: View {
    @Binding var links: [WorkoutLink]

    var body: some View {
        ForEach($links) { $link in
            LinkFields(link: $link) {
                links.removeAll { $0.id == link.id }
            }
        }
        Button("링크 추가", systemImage: "plus") {
            links.append(WorkoutLink())
        }
        .rowButtonStyle()
    }
}

private struct LinkFields: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var link: WorkoutLink
    let delete: () -> Void

    var body: some View {
        let layout = horizontalSizeClass == .compact || dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(spacing: Spacing.medium))
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.medium) {
                layout {
                    TextField("링크 제목", text: $link.title, prompt: Text("제목(선택)"))
                        .frame(minHeight: 44)
                        .accessibilityLabel("링크 제목")
                    TextField("링크 주소", text: $link.address, prompt: Text(verbatim: "https://"))
                        .frame(minHeight: 44)
                        .accessibilityLabel("링크 주소")
                        .autocorrectionDisabled()
#if !os(macOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
#endif
                }
                .labelsHidden()
                Button(role: .destructive, action: delete) {
                    Image(systemName: "minus.circle")
                        .touchTarget()
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("링크 삭제")
                .help("링크 삭제")
            }
            if !link.isEmpty && link.url == nil {
                Text(verbatim: "https://로 시작하는 웹 주소를 적어 주세요")
                    .font(.caption)
            }
        }
    }
}
