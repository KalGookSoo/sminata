//

import SwiftUI
import SwiftData

/// 받은 운동계획을 추가하기 전에 확인하고 시작일을 고르는 화면.
struct PlanImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State var planImport: PlanImport
    /// 공식 프로그램을 다른 사람에게 보낼 링크. 받은 운동계획이면 `nil`이다.
    var link: URL?
    @State private var isSaveFailed = false

    var body: some View {
        let items = planImport.items
        let addedCount = items.count { !$0.isSkipped }
        let days = days(items)
        let weekCount = items.map(\.week).max() ?? 1
        NavigationStack {
            Form {
                if let program = planImport.program {
                    ProgramSection(program: program)
                }
                if let link {
                    ShareLink("링크로 보내기", item: link)
                        .rowButtonStyle()
                }
                Section {
                    DatePicker("시작일", selection: $planImport.startDate, displayedComponents: .date)
                    LabeledContent("기간") {
                        Text("\(weekCount)주, 운동일 \(days.count)일").monospacedDigit()
                    }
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
                ForEach(days, id: \.date) { day in
                    Section {
                        ForEach(day.items) { item in
                            PlanRow(plan: item.plan, isSkipped: item.isSkipped)
                        }
                    } header: {
                        let date = day.date.formatted(.dateTime.year().month().day().weekday())
                        Text(weekCount > 1 ? "\(day.items[0].week)주차 · \(date)" : date)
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
        .frame(minWidth: SheetSize.width, minHeight: SheetSize.height)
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

/// 보낸 사람이 적은 프로그램 정보. 적지 않은 항목은 보여 주지 않는다.
private struct ProgramSection: View {
    let program: PlanFile.Program

    var body: some View {
        Section("프로그램") {
            if let name = program.name {
                Text(name).font(.headline)
            }
            if let description = program.description {
                Text(description)
            }
            if let difficulty = program.difficulty {
                LabeledContent("난이도", value: difficulty)
            }
            if let author = program.author {
                LabeledContent("만든 사람", value: author)
            }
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
                Text(plan.plan).foregroundStyle(.secondary)
            }
            if let links = plan.links {
                Text(links).foregroundStyle(.secondary)
            }
            if isSkipped {
                Text("이 날짜에 이미 추가한 계획이라 건너뜁니다")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
