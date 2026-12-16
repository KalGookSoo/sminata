//

import SwiftUI
import SwiftData

struct WorkoutEditorView: View {
    private enum SuggestedField {
        case exercise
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
            ScrollViewReader { proxy in
                Form {
                    Section {
                        DatePicker("운동일", selection: $draft.date, displayedComponents: .date)
                        field("종목", text: $draft.exercise, prompt: "백스쿼트")
                            .focused($focusedField, equals: .exercise)
                            .id(SuggestedField.exercise)
                        suggestions(for: .exercise, text: $draft.exercise, history: history.map(\.exercise))
                    }
                    Section {
                        field("부하", text: $draft.load, prompt: "60kg")
                        field("횟수", text: $draft.reps, prompt: "5")
                        field("세트 수", text: $draft.sets, prompt: "5")
                        field("운동 방식", text: $draft.method, prompt: "E2MOM")
                            .focused($focusedField, equals: .method)
                            .id(SuggestedField.method)
                        suggestions(for: .method, text: $draft.method, history: history.map(\.method))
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
                // 제안 목록이 키보드에 가리지 않도록 입력 중인 칸을 위로 올린다.
                .onChange(of: focusedField) { _, field in
                    if let field {
                        withAnimation { proxy.scrollTo(field, anchor: .top) }
                    }
                }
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
            TextField(title, text: text, prompt: Text(prompt), axis: .vertical)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
        }
    }

    @ViewBuilder
    private func suggestions(for field: SuggestedField, text: Binding<String>, history: [String]) -> some View {
        if focusedField == field {
            ForEach(InputSuggestions.matching(text.wrappedValue, in: history), id: \.self) { suggestion in
                Button(suggestion, systemImage: "clock.arrow.circlepath") {
                    text.wrappedValue = suggestion
                    focusedField = nil
                }
            }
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
