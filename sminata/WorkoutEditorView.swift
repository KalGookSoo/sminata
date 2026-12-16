//

import SwiftUI
import SwiftData

struct WorkoutEditorView: View {
    private enum SuggestedField {
        case exercise
        case load
        case method
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// 수정할 기록. 새로 작성할 때는 `nil`이다.
    private let log: WorkoutLog?
    private let original: WorkoutDraft
    @State private var draft: WorkoutDraft
    @State private var isSaveFailed = false

    /// 최근에 작성한 기록부터. 이전에 쓴 값을 제안할 때 쓴다.
    @Query(sort: \WorkoutLog.createdAt, order: .reverse)
    private var history: [WorkoutLog]
    @FocusState private var focusedField: SuggestedField?

    init(log: WorkoutLog? = nil) {
        self.init(log: log, draft: log.map { WorkoutDraft($0) } ?? WorkoutDraft())
    }

    /// 운동일을 채운 새 기록을 작성한다.
    init(date: Date) {
        var draft = WorkoutDraft()
        draft.date = date
        self.init(log: nil, draft: draft)
    }

    /// 기존 기록의 내용을 채운 새 기록을 작성한다.
    init(copying log: WorkoutLog) {
        self.init(log: nil, draft: WorkoutDraft(copying: log))
    }

    private init(log: WorkoutLog?, draft: WorkoutDraft) {
        self.log = log
        original = draft
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("운동일", selection: $draft.date, displayedComponents: .date)
                    suggestedField("종목", .exercise, prompt: "백스쿼트")
                }
                Section {
                    LabeledContent {
                        textField("부하", text: $draft.load, prompt: "60kg")
                            .focused($focusedField, equals: .load)
                            .suggestsInput(matches(for: .load), isFocused: focusedField == .load)
                    } label: {
                        LoadFieldLabel(load: draft.load)
                    }
                    field("횟수", text: $draft.reps, prompt: "5")
                    field("세트 수", text: $draft.sets, prompt: "5")
                    suggestedField("운동 방식", .method, prompt: "E2MOM")
                }
                Section("계획") {
                    longField("계획", text: $draft.plan)
                }
                Section("결과") {
                    Picker("성공 여부", selection: $draft.status) {
                        ForEach(WorkoutStatus.allCases, id: \.self) { status in
                            Text(status.title).tag(status)
                        }
                    }
                    longField("결과", text: $draft.result)
                }
            }
            .formStyle(.grouped)
            .inputSuggestionPanel(
                focusedField.map(matches) ?? [],
                systemImage: focusedField == .load ? "scalemass" : "clock.arrow.circlepath"
            ) { match in
                if let focusedField { text(for: focusedField).wrappedValue = match }
                focusedField = nil
            }
            .navigationTitle(log == nil ? "새 일정" : "일정 수정")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장", action: save)
                        .disabled(!draft.canSave)
                }
            }
            .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
        }
        .interactiveDismissDisabled(draft != original)
#if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
#endif
    }

    private func field(_ title: String, text: Binding<String>, prompt: String) -> some View {
        LabeledContent(title) {
            textField(title, text: text, prompt: prompt)
        }
    }

    private func textField(_ title: String, text: Binding<String>, prompt: String) -> some View {
        TextField(title, text: text, prompt: Text(prompt), axis: .vertical)
            .labelsHidden()
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
    }

    /// 이전에 쓴 값을 제안하는 칸.
    private func suggestedField(_ title: String, _ suggested: SuggestedField, prompt: String) -> some View {
        field(title, text: text(for: suggested), prompt: prompt)
            .focused($focusedField, equals: suggested)
            .suggestsInput(matches(for: suggested), isFocused: focusedField == suggested)
    }

    private func text(for field: SuggestedField) -> Binding<String> {
        switch field {
        case .exercise: $draft.exercise
        case .load: $draft.load
        case .method: $draft.method
        }
    }

    private func matches(for field: SuggestedField) -> [String] {
        switch field {
        case .exercise: InputSuggestions.matching(draft.exercise, in: history.map(\.exercise))
        case .load: Weight.suggestions(for: draft.load)
        case .method: InputSuggestions.matching(draft.method, in: history.map(\.method))
        }
    }

    private func longField(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text, axis: .vertical)
            .labelsHidden()
            .lineLimit(3...)
            .accessibilityLabel(title)
    }

    private func save() {
        if let log {
            draft.apply(to: log)
        } else {
            let log = WorkoutLog(date: draft.date, exercise: draft.exercise)
            draft.apply(to: log)
            modelContext.insert(log)
        }
        // 자동 저장을 기다리는 동안 앱이 종료되면 입력이 사라지므로 바로 저장한다.
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            isSaveFailed = true
        }
    }
}

#Preview {
    WorkoutEditorView()
        .modelContainer(for: WorkoutLog.self, inMemory: true)
}
