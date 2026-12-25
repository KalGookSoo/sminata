//

import SwiftUI

extension EnvironmentValues {
    /// 고른 줄처럼 옅은 강조색을 깐 바탕 위인지. 배지와 버튼의 글자색을 진하게 한다.
    @Entry var isOnTint = false
}

extension Color {
    /// 옅게 칠한 바탕 위에서 대비가 모자라지 않게 글자색을 섞은 색.
    var strengthened: Color { mix(with: .primary, by: 0.35) }
}

private struct BadgeStyle: ViewModifier {
    @Environment(\.backgroundProminence) private var backgroundProminence
    @Environment(\.isOnTint) private var isOnTint
    let color: Color
    /// 아직 수행하지 않은 일정은 채우지 않고 점선 테두리로 구분한다.
    let isOutlined: Bool

    func body(content: Content) -> some View {
        // 선택된 목록 행처럼 강조색 배경 위에서는 상태색이 묻히므로 흰색을 쓴다.
        let color = backgroundProminence == .increased ? .white : isOnTint ? color.strengthened : color
        content
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(color.opacity(isOutlined ? 0 : 0.15), in: Capsule())
            .overlay {
                if isOutlined {
                    Capsule().strokeBorder(color, style: .pending)
                }
            }
    }
}

extension StrokeStyle {
    /// 아직 수행하지 않아 비어 있는 것을 나타내는 점선.
    static let pending = StrokeStyle(lineWidth: 1, dash: [3, 2])
}

struct StatusBadge: View {
    let progress: WorkoutProgress

    var body: some View {
        // Label은 목록 안에서 아이콘 너비를 넓게 잡으므로 직접 배치한다.
        HStack(spacing: Spacing.small) {
            Image(systemName: progress.systemImage)
                .accessibilityHidden(true)
            Text(progress.title)
        }
        .modifier(BadgeStyle(color: progress.color, isOutlined: progress.isPending))
    }
}

extension WorkoutProgress {
    var color: Color {
        switch self {
        case .planned: .statusPlanned
        case .success: .statusSuccess
        case .failure: .statusFailure
        case .completed: .primary
        case .missed: .secondary
        }
    }

    var systemImage: String {
        switch self {
        case .planned: "calendar"
        case .missed: "exclamationmark"
        case .completed: "flag"
        case .success: "checkmark"
        case .failure: "xmark"
        }
    }
}

extension WorkoutProgress {
    /// 하루의 상태를 하나씩만, 자리가 모자라도 실패와 미수행이 빠지지 않도록 먼저 적는다.
    static func calendarStates(of progresses: [WorkoutProgress]) -> [WorkoutProgress] {
        [.failure, .missed, .planned, .completed, .success].filter(progresses.contains)
    }

    /// 배지와 같은 기호를 원 안에 넣는다. 수행한 일정은 채운 원, 아직 수행하지 않은 일정은 빈 원이다.
    var markImage: String {
        "\(systemImage).circle\(isPending ? "" : ".fill")"
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.large) {
        ForEach(WorkoutProgress.allCases, id: \.self) { progress in
            VStack(alignment: .leading, spacing: Spacing.medium) {
                HStack {
                    Text("백스쿼트")
                        .font(.headline)
                    Spacer()
                    StatusBadge(progress: progress)
                }
                Text("60kg · 5회 · 5세트")
                    .monospacedDigit()
            }
            .cardStyle()
        }
    }
    .padding(Spacing.large)
}
