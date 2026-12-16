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
    @State private var isSaveFailed = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(log.exercise).font(.headline)
                    WorkoutSummary(load: log.load, reps: log.reps, sets: log.sets, method: log.method)
                }
                if !log.plan.isEmpty {
                    Section("계획") { Text(log.plan) }
                }
                Section("결과") {
                    Picker("성공 여부", selection: $status) {
                        ForEach([WorkoutStatus.planned, .success, .failure], id: \.self) { status in
                            Text(status.title).tag(status)
                        }
                    }
                    TextField("결과", text: $result, axis: .vertical)
                        .labelsHidden()
                        .lineLimit(3...)
                        .accessibilityLabel("결과")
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
                        .disabled(!hasInput)
                }
            }
            .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
        }
        .interactiveDismissDisabled(hasInput)
#if os(macOS)
        .frame(minWidth: 420, minHeight: 360)
#endif
    }

    private var hasInput: Bool {
        status != .planned || !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func save() {
        log.status = status
        log.result = result
        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            isSaveFailed = true
        }
    }
}
