//

import SwiftUI
import SwiftData

struct OneRepMaxEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// 수정할 기록. 새로 작성할 때는 `nil`이다.
    private let record: OneRepMax?
    private let original: OneRepMaxDraft
    /// 새 기록을 저장한 뒤에 부른다. 기존 기록을 수정할 때는 부르지 않는다.
    private let onAdd: (OneRepMax) -> Void
    @State private var draft: OneRepMaxDraft
    @State private var isSaveFailed = false
    @FocusState private var isLoadFocused: Bool

    init(record: OneRepMax? = nil, onAdd: @escaping (OneRepMax) -> Void = { _ in }) {
        let draft = record.map { OneRepMaxDraft($0) } ?? OneRepMaxDraft()
        self.record = record
        original = draft
        self.onAdd = onAdd
        _draft = State(initialValue: draft)
    }

    var body: some View {
        NavigationStack {
            Form {
                field("종목", text: $draft.exercise, prompt: "백스쿼트")
                LabeledContent {
                    textField("부하", text: $draft.load, prompt: "100kg")
                        .focused($isLoadFocused)
                        .suggestsInput(Weight.suggestions(for: draft.load))
                } label: {
                    LoadFieldLabel(load: draft.load)
                }
                DatePicker("달성일", selection: $draft.date, displayedComponents: .date)
            }
            .formStyle(.grouped)
            .inputSuggestionPanel(
                isLoadFocused ? Weight.suggestions(for: draft.load) : nil, systemImage: "scalemass"
            ) { suggestion in
                draft.load = suggestion
                isLoadFocused = false
            }
            .navigationTitle(record == nil ? "새 1RM" : "1RM 수정")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장", action: save)
#if os(macOS)
                        // 여러 줄을 적는 칸에서는 Return이 줄을 바꾸므로 ⌘를 함께 누른다.
                        .keyboardShortcut(.return, modifiers: .command)
#endif
                        .disabled(!draft.canSave)
                }
            }
            .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
        }
        .interactiveDismissDisabled(draft != original)
#if os(macOS)
        .frame(minWidth: SheetSize.width, minHeight: 240)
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

    private func save() {
        var added: OneRepMax?
        if let record {
            draft.apply(to: record)
        } else {
            let record = OneRepMax(date: draft.date, exercise: draft.exercise, load: draft.load)
            modelContext.insert(record)
            added = record
        }
        // 자동 저장을 기다리는 동안 앱이 종료되면 입력이 사라지므로 바로 저장한다.
        do {
            try modelContext.save()
            if let added { onAdd(added) }
            dismiss()
        } catch {
            modelContext.rollback()
            isSaveFailed = true
        }
    }
}

#Preview {
    OneRepMaxEditorView()
        .modelContainer(for: OneRepMax.self, inMemory: true)
}
