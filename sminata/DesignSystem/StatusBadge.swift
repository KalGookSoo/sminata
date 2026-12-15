//

import SwiftUI

private struct BadgeStyle: ViewModifier {
    @Environment(\.backgroundProminence) private var backgroundProminence
    let color: Color

    func body(content: Content) -> some View {
        // 선택된 목록 행처럼 강조색 배경 위에서는 상태색이 묻히므로 흰색을 쓴다.
        let color = backgroundProminence == .increased ? .white : color
        content
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(color.opacity(0.15), in: Capsule())
    }
}

struct StatusBadge: View {
    let status: WorkoutStatus

    var body: some View {
        // Label은 목록 안에서 아이콘 너비를 넓게 잡으므로 직접 배치한다.
        HStack(spacing: Spacing.small) {
            Image(systemName: systemImage)
                .accessibilityHidden(true)
            Text(status.title)
        }
        .modifier(BadgeStyle(color: color))
    }

    private var systemImage: String {
        switch status {
        case .planned: "calendar"
        case .success: "checkmark"
        case .failure: "xmark"
        }
    }

    private var color: Color {
        switch status {
        case .planned: .statusPlanned
        case .success: .statusSuccess
        case .failure: .statusFailure
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.large) {
        ForEach(WorkoutStatus.allCases, id: \.self) { status in
            VStack(alignment: .leading, spacing: Spacing.medium) {
                HStack {
                    Text("백스쿼트")
                        .font(.headline)
                    Spacer()
                    StatusBadge(status: status)
                }
                Text("60kg · 5회 · 5세트")
                    .monospacedDigit()
            }
            .cardStyle()
        }
    }
    .padding(Spacing.large)
}
