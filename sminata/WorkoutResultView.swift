//

import SwiftUI
import SwiftData

/// 계획을 보면서 결과와 성공 여부만 입력하는 화면.
struct WorkoutResultView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let log: WorkoutLog

    @State private var status = WorkoutStatus.planned
    @State private var result = ""
    @State private var links: [WorkoutLink] = []
    @State private var isSaveFailed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(log.exercise).font(.headline)
                    WorkoutSummary(load: log.load, reps: log.reps, sets: log.sets, method: log.method)
                }
                if !log.plan.isEmpty || !log.planLinks.isEmpty {
                    Section("계획") {
                        if !log.plan.isEmpty {
                            Text(log.plan.linkingWebAddresses)
                        }
                        ForEach(WorkoutLink.links(in: log.planLinks)) { link in
                            if let url = link.url {
                                Link(link.title.isEmpty ? link.address : link.title, destination: url)
                                    .rowButtonStyle()
                            }
                        }
                    }
                }
                Section("결과") {
                    Picker("성공 여부", selection: $status) {
                        ForEach(WorkoutStatus.allCases, id: \.self) { status in
                            Text(status.title).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    NoteEditor(title: "결과", text: $result, prompt: "예: 6라운드부터 호흡이 무너져 실패")
                    LinkEditor(links: $links)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("결과 입력")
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
                        .disabled(!hasInput || !WorkoutLink.canSave(links))
                }
            }
            .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
        }
        .interactiveDismissDisabled(hasInput)
#if os(macOS)
        .frame(minWidth: SheetSize.width, minHeight: 360)
#endif
    }

    private var hasInput: Bool {
        status != .planned || !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !links.allSatisfy(\.isEmpty)
    }

    private func save() {
        log.status = status
        log.result = result
        log.resultLinks = WorkoutLink.text(of: links)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            isSaveFailed = true
        }
    }
}
