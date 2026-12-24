//

import SwiftUI

/// 부하를 오른쪽에 크게 적은 일정 한 줄.
struct WorkoutRow: View {
    @Environment(\.today) private var today
    let log: WorkoutLog

    var body: some View {
        let progress = log.progress(on: today)
        VStack(alignment: .leading, spacing: Spacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        titleLine(progress)
                        summary
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    load.fixedSize()
                }
                HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        exercise.fixedSize()
                        StatusBadge(progress: progress)
                        summary
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    load.fixedSize()
                }
                // 부하가 길거나 글자가 크면 자르거나 종목을 밀어내지 않고, 부하를 아래로 내려 줄을 바꾼다.
                VStack(alignment: .leading, spacing: Spacing.small) {
                    ViewThatFits(in: .horizontal) {
                        titleLine(progress)
                        VStack(alignment: .leading, spacing: Spacing.small) {
                            exercise
                            StatusBadge(progress: progress)
                        }
                    }
                    load
                    summary
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            // 수행한 일정은 결과를, 아직 수행하지 않은 일정은 계획을 보여 준다.
            let note = progress.isDone ? log.result : log.plan
            if !note.isEmpty {
                Text(note.showingCardTitles)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }

    private func titleLine(_ progress: WorkoutProgress) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
            exercise
            StatusBadge(progress: progress)
        }
        .fixedSize()
    }

    private var exercise: some View {
        Text(log.exercise).font(.headline)
    }

    /// 단위까지 적은 무게는 숫자를 크게, 단위를 작게 적고, 그 밖의 부하는 적은 그대로 크게 적는다.
    @ViewBuilder
    private var load: some View {
        let load = Weight.displayed(log.load)
        if let parts = Weight.parts(of: load) {
            Text("\(Text(verbatim: parts.number))\(Text(verbatim: parts.unit).font(.subheadline.weight(.semibold)))")
                .font(.title2.bold())
                .monospacedDigit()
        } else if !load.isEmpty {
            Text(load)
                .font(.title2.bold())
                .monospacedDigit()
        }
    }

    /// 길면 부하를 아래로 내리는 대신 줄을 바꾸도록, 필요한 너비를 0으로 알린다.
    private var summary: some View {
        WorkoutSummary(load: "", reps: log.reps, sets: log.sets, method: log.method)
            .frame(idealWidth: 0, alignment: .leading)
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
                .monospacedDigit()
        }
    }

    private var text: String {
        [
            Weight.displayed(load),
            reps.isEmpty ? "" : "횟수 \(reps)",
            sets.isEmpty ? "" : "세트 \(sets)",
            method,
        ]
        .filter { !$0.isEmpty }
        .joined(separator: " · ")
    }
}
