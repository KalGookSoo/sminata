//

import SwiftUI

/// 선택 모드에서는 체크 표시를 켜고 끄는 일정. `checked`가 `nil`이면 평소의 줄이다.
/// 평소와 선택 모드가 같은 목록을 쓰도록 줄만 바꾼다. 목록을 바꾸면 보고 있던 위치를 잃는다.
struct CheckableWorkoutRow: View {
    let log: WorkoutLog
    @Binding var checked: Set<WorkoutLog.ID>?

    var body: some View {
        // `if`를 바로 두면 목록이 다른 줄로 보고 새로 만들어, Mac에서 보고 있던 위치가 밀린다.
        HStack(spacing: 0) {
            if let checked {
                let isChecked = checked.contains(log.id)
                Button {
                    self.checked = checked.symmetricDifference([log.id])
                } label: {
                    HStack(spacing: Spacing.large) {
                        Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(isChecked ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                            .imageScale(.large)
                            .accessibilityHidden(true)
                        WorkoutRow(log: log)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isChecked ? .isSelected : [])
            } else {
                WorkoutRow(log: log)
            }
        }
        .selectionDisabled(checked != nil)
    }
}

/// 일정 묶음의 제목. 선택 모드에서는 묶음의 일정을 모두 고르거나 해제하는 버튼을 함께 둔다.
struct CheckableSectionHeader: View {
    let title: String
    let logs: [WorkoutLog]
    @Binding var checked: Set<WorkoutLog.ID>?

    var body: some View {
        HStack {
            Text(title).monospacedDigit()
            if let checked, !logs.isEmpty {
                let ids = Set(logs.map(\.id))
                let isAllChecked = checked.isSuperset(of: ids)
                let action = isAllChecked ? "선택 해제" : "모두 선택"
                Spacer()
                Button {
                    self.checked = isAllChecked ? checked.subtracting(ids) : checked.union(ids)
                } label: {
                    Text(action).touchTarget()
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.tint)
                // 선택 모드로 바꿀 때 제목이 높아져 목록이 밀리지 않게 한다.
                .padding(.vertical, -Spacing.large)
                .accessibilityLabel("\(title) \(action)")
            }
        }
    }
}
