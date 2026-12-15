//

import SwiftUI
import SwiftData

/// 받은 운동계획을 추가하기 전에 확인하고 시작일을 고르는 화면.
struct PlanImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State var planImport: PlanImport
    @State private var isSaveFailed = false

    var body: some View {
        let items = planImport.items
        let addedCount = items.count { !$0.isSkipped }
        NavigationStack {
            Form {
                Section {
                    DatePicker("시작일", selection: $planImport.startDate, displayedComponents: .date)
                    LabeledContent("추가") {
                        Text("\(addedCount)개").monospacedDigit()
                    }
                    if addedCount < items.count {
                        LabeledContent("건너뜀") {
                            Text("\(items.count - addedCount)개").monospacedDigit()
                        }
                    }
                } footer: {
                    Text("시작일을 바꾸면 간격을 유지한 채 전체 일정이 옮겨집니다.")
                }
                ForEach(days(items), id: \.date) { day in
                    Section {
                        ForEach(day.items) { item in
                            PlanRow(plan: item.plan, isSkipped: item.isSkipped)
                        }
                    } header: {
                        Text(day.date, format: .dateTime.year().month().day().weekday())
                            .monospacedDigit()
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("받은 운동계획")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("추가", action: save)
                        .disabled(addedCount == 0)
                }
            }
            .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
        }
#if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
#endif
    }

    private func days(_ items: [PlanImport.Item]) -> [(date: Date, items: [PlanImport.Item])] {
        Dictionary(grouping: items, by: \.date)
            .sorted { $0.key < $1.key }
            .map { (date: $0.key, items: $0.value) }
    }

    private func save() {
        do {
            try planImport.save(in: modelContext)
            dismiss()
        } catch {
            isSaveFailed = true
        }
    }
}

/// 운동계획 파일에 들어 있는 계획 하나.
struct PlanRow: View {
    let plan: PlanFile.Plan
    var isSkipped = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(plan.exercise).font(.headline)
            WorkoutSummary(load: plan.load, reps: plan.reps, sets: plan.sets, method: plan.method)
            if !plan.plan.isEmpty {
                Text(plan.plan)
            }
            if isSkipped {
                Text("이미 추가한 계획이라 건너뜁니다")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
