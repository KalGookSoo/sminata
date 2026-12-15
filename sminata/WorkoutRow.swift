//

import SwiftUI

struct WorkoutRow: View {
    let log: WorkoutLog

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    exercise
                    Spacer()
                    StatusBadge(status: log.status)
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    exercise
                    StatusBadge(status: log.status)
                }
                // 긴 종목을 잘라내지 않고 줄을 바꾼다.
                .fixedSize(horizontal: false, vertical: true)
            }
            WorkoutSummary(load: log.load, reps: log.reps, sets: log.sets, method: log.method)
        }
    }

    private var exercise: some View {
        Text(log.exercise).font(.headline)
    }
}

/// 부하, 횟수, 세트 수, 운동 방식을 한 줄로 이어 보여 준다. 모두 비어 있으면 아무것도 보여 주지 않는다.
struct WorkoutSummary: View {
    let load: String
    let reps: String
    let sets: String
    let method: String

    var body: some View {
        if !text.isEmpty {
            Text(text)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private var text: String {
        [
            load,
            reps.isEmpty ? "" : "횟수 \(reps)",
            sets.isEmpty ? "" : "세트 \(sets)",
            method,
        ]
        .filter { !$0.isEmpty }
        .joined(separator: " · ")
    }
}
