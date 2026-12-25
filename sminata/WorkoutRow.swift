//

import SwiftUI

/// 종목과 상태, 볼륨, 계획, 결과를 한 줄씩 적은 일정. 넘치는 글은 줄이고 빈 값도 자리를 남겨, 글자 크기가 같으면 높이가 모두 같다.
struct WorkoutRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isOnTint) private var isOnTint
    @Environment(\.today) private var today

    let log: WorkoutLog
    /// 상태 배지가 있는 줄의 오른쪽 끝에 `DetailButton`을 겹쳐 놓을 자리를 비워 둘지.
    var reservesDetailButton = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                title
                volume
            }
            VStack(alignment: .leading, spacing: Spacing.small) {
                note("계획", log.plan)
                note("결과", log.result)
            }
        }
    }

    @ViewBuilder
    private var title: some View {
        let exercise = Text(log.exercise.onOneLine).font(.headline)
        let sampleExercise = Text(verbatim: "가").font(.headline)
        let sampleBadge = StatusBadge(progress: .planned)
        // 글자가 아주 크면 배지와 버튼이 종목명을 밀어내므로 아래에 둔다.
        if dynamicTypeSize.isAccessibilitySize {
            line(like: sampleExercise) { exercise }
            line(like: sampleBadge) { badge }
                .alignmentGuide(.detailButton) { $0[.firstTextBaseline] }
        } else {
            line(like: HStack(alignment: .firstTextBaseline) { sampleExercise; sampleBadge }) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
                    exercise
                    badge
                }
            }
            .alignmentGuide(.detailButton) { $0[.firstTextBaseline] }
        }
    }

    private var badge: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
            StatusBadge(progress: log.progress(on: today)).fixedSize()
            if reservesDetailButton {
                Spacer(minLength: 0)
                DetailButton(exercise: "") {}.hidden()
            }
        }
    }

    /// 부하를 맨 앞에 크고 굵게 적고 횟수, 세트 수, 운동 방식을 잇는다.
    private var volume: some View {
        let load = Weight.displayed(log.load).onOneLine
        let loadText = Text(load).font(.title3.bold())
        let rest = WorkoutSummary.text(reps: log.reps, sets: log.sets, method: log.method).onOneLine
        return line(like: Text(verbatim: "가").font(.title3.bold())) {
            if load.isEmpty {
                rest.isEmpty ? emptyMark : Text(rest)
            } else {
                rest.isEmpty ? loadText : Text("\(loadText)\(Text(verbatim: " · \(rest)"))")
            }
        }
        .monospacedDigit()
        .accessibilityHidden(load.isEmpty && rest.isEmpty)
    }

    private func note(_ title: String, _ note: String) -> some View {
        let note = note.showingCardTitles.onOneLine
        return line(like: Text(verbatim: "가")) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .fixedSize()
                note.isEmpty ? emptyMark : Text(note)
            }
        }
        .font(.callout)
        .foregroundStyle(isOnTint ? .primary : .secondary)
        .accessibilityHidden(note.isEmpty)
    }

    private var emptyMark: Text {
        Text(verbatim: "–").foregroundStyle(.tertiary)
    }

    /// 글의 길이나 글자의 종류와 관계없이 `sample`과 높이가 같은 한 줄.
    private func line(like sample: some View, @ViewBuilder content: () -> some View) -> some View {
        sample
            .hidden()
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .leadingFirstTextBaseline) { content().lineLimit(1) }
    }
}

/// 일정의 상세를 여는 버튼. `WorkoutRow`가 비워 둔 자리에 `detailButton`으로 맞춰 겹친다.
struct DetailButton: View {
    let exercise: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.small / 2) {
                Text("상세")
                Image(systemName: "chevron.forward").imageScale(.small)
            }
            .fixedSize()
        }
        .buttonStyle(.capsule())
        .help("상세")
        .accessibilityLabel("\(exercise) 상세")
    }
}

extension VerticalAlignment {
    private enum DetailButtonAlignment: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.firstTextBaseline] }
    }

    static let detailButton = VerticalAlignment(DetailButtonAlignment.self)
}

private extension String {
    /// 여러 줄로 된 글을 빈칸으로 이은 한 줄.
    var onOneLine: String {
        split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}

/// 부하, 횟수, 세트 수, 운동 방식을 한 줄로 이어 보여 준다. 모두 비어 있으면 아무것도 보여 주지 않는다.
struct WorkoutSummary: View {
    let load: String
    let reps: String
    let sets: String
    let method: String

    var body: some View {
        let text = Self.text(load: load, reps: reps, sets: sets, method: method)
        if !text.isEmpty {
            Text(text)
                .monospacedDigit()
        }
    }

    static func text(load: String = "", reps: String, sets: String, method: String) -> String {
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
