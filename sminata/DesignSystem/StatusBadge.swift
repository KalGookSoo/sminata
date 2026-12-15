//

import SwiftUI

private struct BadgeStyle: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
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
        Label(title, systemImage: systemImage)
            .modifier(BadgeStyle(color: color))
    }

    private var title: String {
        switch status {
        case .planned: "예정"
        case .success: "성공"
        case .failure: "실패"
        }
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
