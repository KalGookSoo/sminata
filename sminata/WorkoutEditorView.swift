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
            Form {
                Section {
                    DatePicker("운동일", selection: $draft.date, displayedComponents: .date)
                    suggestedField("종목", .exercise, prompt: "백스쿼트")
                }
                Section {
                    field("부하", text: $draft.load, prompt: "60kg")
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
#if !os(macOS)
            .overlayPreferenceValue(SuggestedFieldAnchorKey.self) { anchor in
                floatingSuggestions(at: anchor)
            }
#endif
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
#if os(iOS)
                if isPhone, let focusedField, !matches(for: focusedField).isEmpty {
                    ToolbarItem(placement: .keyboard) {
                        ScrollView(.horizontal) {
                            HStack(spacing: Spacing.medium) {
                                suggestionButtons(for: focusedField)
                                    .buttonStyle(.bordered)
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }
#endif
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

    /// 이전에 쓴 값을 폼 높이가 바뀌지 않게 띄워서 제안하는 칸. iPhone에서는 키보드 위에 제안한다.
    private func suggestedField(_ title: String, _ suggested: SuggestedField, prompt: String) -> some View {
        field(title, text: text(for: suggested), prompt: prompt)
            .focused($focusedField, equals: suggested)
#if os(macOS)
            .textInputSuggestions(matches(for: suggested), id: \.self) { match in
                Text(match).textInputCompletion(match)
            }
#else
            .anchorPreference(key: SuggestedFieldAnchorKey.self, value: .bounds) { anchor in
                focusedField == suggested ? anchor : nil
            }
#endif
    }

#if !os(macOS)
    private var isPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }

    /// 입력 중인 칸 바로 옆에 겹쳐 띄우는 제안 목록. `popover`는 떠 있는 동안 다른 칸과 버튼을 누르지 못하게 막아서 쓰지 않는다.
    @ViewBuilder
    private func floatingSuggestions(at anchor: Anchor<CGRect>?) -> some View {
        if !isPhone, let anchor, let focusedField, !matches(for: focusedField).isEmpty {
            GeometryReader { proxy in
                let frame = proxy[anchor]
                // 아래쪽 칸은 목록이 키보드에 가리지 않도록 칸 위에 띄운다.
                let isBelow = frame.midY < proxy.size.height / 2
                VStack(alignment: .leading, spacing: Spacing.large) {
                    suggestionButtons(for: focusedField)
                }
                .padding(Spacing.large)
                .background(.regularMaterial, in: .rect(cornerRadius: Spacing.large))
                .shadow(radius: Spacing.medium)
                .frame(
                    width: frame.width,
                    height: max(0, (isBelow ? proxy.size.height - frame.maxY : frame.minY) - Spacing.medium),
                    alignment: isBelow ? .topTrailing : .bottomTrailing
                )
                .offset(x: frame.minX, y: isBelow ? frame.maxY + Spacing.medium : 0)
            }
        }
    }

    private func suggestionButtons(for field: SuggestedField) -> some View {
        ForEach(matches(for: field), id: \.self) { match in
            Button(match, systemImage: "clock.arrow.circlepath") {
                text(for: field).wrappedValue = match
                focusedField = nil
            }
            .help(match)
        }
    }
#endif

    private func text(for field: SuggestedField) -> Binding<String> {
        switch field {
        case .exercise: $draft.exercise
        case .method: $draft.method
        }
    }

    private func matches(for field: SuggestedField) -> [String] {
        let values = switch field {
        case .exercise: history.map(\.exercise)
        case .method: history.map(\.method)
        }
        return InputSuggestions.matching(text(for: field).wrappedValue, in: values)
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

#if !os(macOS)
/// 입력 중인 칸의 위치.
private struct SuggestedFieldAnchorKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}
#endif

#Preview {
    WorkoutEditorView()
        .modelContainer(for: WorkoutLog.self, inMemory: true)
}
