//

import SwiftUI

/// PR 카드 이미지의 값. 화면이 아니라 크기가 정해진 이미지이므로 글자 크기와 색을 고정한다.
enum PRCardStyle {
    /// 스토리 비율(9:16). `scale`을 곱하면 1080×1920 픽셀이다.
    static let size = CGSize(width: 360, height: 640)
    static let scale: CGFloat = 3
    /// 인스타그램 버튼이 가리는 위아래를 비우고 가운데에 놓는 원소 칸.
    static let cellSize = CGSize(width: 296, height: 370)
    static let cornerRadius: CGFloat = 28
    static let padding: CGFloat = 24
    static let spacing: CGFloat = 12

    static let exerciseSize: CGFloat = 32
    static let exerciseHeight: CGFloat = 84
    static let loadSize: CGFloat = 80
    static let unitSize: CGFloat = 24
    static let captionSize: CGFloat = 18
    static let previousHeight: CGFloat = 46

    static let secondary = Color.white.opacity(0.75)
    static let background = Color(red: 0.07, green: 0.09, blue: 0.24)
    /// 앱 아이콘의 금속 광택.
    static let cell = LinearGradient(
        stops: [
            .init(color: Color(red: 0.44, green: 0.53, blue: 0.99), location: 0),
            .init(color: Color(red: 0.24, green: 0.32, blue: 0.84), location: 0.38),
            .init(color: Color(red: 0.33, green: 0.41, blue: 0.92), location: 0.58),
            .init(color: Color(red: 0.15, green: 0.21, blue: 0.63), location: 1),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
