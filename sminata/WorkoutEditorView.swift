//

import SwiftUI
import SwiftData

struct WorkoutEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// 수정할 기록. 새로 작성할 때는 `nil`이다.
    private let log: WorkoutLog?
    private let original: WorkoutDraft
    @State private var draft: WorkoutDraft
    @State private var isSaveFailed = false

    init(log: WorkoutLog? = nil) {
        let draft = log.map { WorkoutDraft($0) } ?? WorkoutDraft()
        self.log = log
        original = draft
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("운동일", selection: $draft.date, displayedComponents: .date)
                    field("종목", text: $draft.exercise, prompt: "백스쿼트")
                }
                Section {
                    field("부하", text: $draft.load, prompt: "60kg")
                    field("횟수", text: $draft.reps, prompt: "5")
                    field("세트 수", text: $draft.sets, prompt: "5")
                    field("운동 방식", text: $draft.method, prompt: "E2MOM")
                }
                Section("계획") {
                    longField("계획", text: $draft.plan)
                }
                Section("결과") {
                    Picker("상태", selection: $draft.status) {
                        ForEach(WorkoutStatus.allCases, id: \.self) { status in
                            Text(status.title).tag(status)
                        }
                    }
                    longField("결과", text: $draft.result)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(log == nil ? "새 기록" : "기록 수정")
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
            TextField(title, text: text, prompt: Text(prompt), axis: .vertical)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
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
