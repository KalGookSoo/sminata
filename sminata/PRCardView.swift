//

import SwiftUI

/// PR 카드를 보내기 전에 확인하고 공유하는 화면.
struct PRCardView: View {
    @Environment(\.dismiss) private var dismiss

    let card: PRCard
    @State private var data: Data?
    @State private var isFailed = false

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                // 화면에 맞게 줄여서 보여 준다. 보내는 이미지의 크기는 그대로다.
                card
                    .clipShape(.rect(cornerRadius: PRCardStyle.cornerRadius))
                    .scaleEffect(min(
                        1, proxy.size.width / PRCardStyle.size.width, proxy.size.height / PRCardStyle.size.height
                    ))
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    .accessibilityElement(children: .combine)
            }
            .padding(Spacing.large)
            .navigationTitle("PR 카드")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if let data {
                        ShareLink("공유", item: PRCardImage(data: data), preview: SharePreview("\(card.exercise) \(card.load)"))
                            .help("공유")
                    }
                }
            }
            .task {
                data = card.png()
                isFailed = data == nil
            }
            .alert("카드를 만들지 못했습니다", isPresented: $isFailed) {}
        }
#if os(macOS)
        .frame(width: SheetSize.width, height: 720)
#endif
    }
}
