//

import SwiftUI
import SwiftData

/// CSV에서 읽은 내용을 저장하기 전에 확인하는 화면.
struct CSVImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.today) private var today

    let csvImport: CSVImport

    @State private var isSaveFailed = false

    var body: some View {
        NavigationStack {
            Form {
                Section(csvImport.kind.title) {
                    count("추가", csvImport.addedCount)
                    count("건너뜀", csvImport.skippedCount)
                    count("오류", csvImport.errors.count)
                }
                if csvImport.skippedCount > 0 {
                    Section {
                        Text("이미 가져온 항목은 건너뜁니다.")
                            .foregroundStyle(.secondary)
                    }
                }
                if !csvImport.errors.isEmpty {
                    Section("가져오지 않는 행") {
                        ForEach(csvImport.errors, id: \.row) { error in
                            VStack(alignment: .leading, spacing: Spacing.small) {
                                Text("\(error.row)행").font(.headline)
                                Text(error.reason).foregroundStyle(.secondary)
                            }
                            .monospacedDigit()
                        }
                    }
                }
                switch csvImport.kind {
                case .workouts:
                    ForEach(days(csvImport.workouts.map(\.draft), date: \.date), id: \.date) { day in
                        Section {
                            ForEach(day.items.indices, id: \.self) { index in
                                WorkoutDraftRow(draft: day.items[index], today: today)
                            }
                        } header: {
                            dayHeader(day.date)
                        }
                    }
                case .oneRepMax:
                    ForEach(days(csvImport.oneRepMaxes.map(\.draft), date: \.date), id: \.date) { day in
                        Section {
                            ForEach(day.items.indices, id: \.self) { index in
                                let draft = day.items[index]
                                LabeledContent(draft.exercise) {
                                    Text(Weight.displayed(draft.load)).monospacedDigit()
                                }
                            }
                        } header: {
                            dayHeader(day.date)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("CSV 가져오기")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("추가", action: save)
                        .disabled(csvImport.addedCount == 0)
                }
            }
            .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
        }
#if os(macOS)
        .frame(minWidth: SheetSize.width, minHeight: SheetSize.height)
#endif
    }

    private func count(_ title: String, _ value: Int) -> some View {
        LabeledContent(title) {
            Text("\(value)개").monospacedDigit()
        }
    }

    /// 파일의 행 순서를 지킨 채 운동일시별로 묶는다.
    private func days<Item>(_ items: [Item], date: (Item) -> Date) -> [(date: Date, items: [Item])] {
        Dictionary(grouping: items, by: date)
            .sorted { $0.key < $1.key }
            .map { (date: $0.key, items: $0.value) }
    }

    private func dayHeader(_ date: Date) -> some View {
        Text(date.formatted(.dateTime.year().month().day().weekday()))
            .monospacedDigit()
    }

    private func save() {
        do {
            try csvImport.save(in: modelContext)
            dismiss()
        } catch {
            isSaveFailed = true
        }
    }
}

/// 가져올 일정 하나. 목록과 달리 계획과 결과를 줄이지 않고 모두 보여 준다.
private struct WorkoutDraftRow: View {
    let draft: WorkoutDraft
    let today: Date

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    exercise
                    Spacer()
                    StatusBadge(progress: progress)
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    exercise
                    StatusBadge(progress: progress)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            WorkoutSummary(load: draft.load, reps: draft.reps, sets: draft.sets, method: draft.method)
            note("계획", draft.plan)
            note("계획 링크", WorkoutLink.text(of: draft.planLinks))
            note("결과", draft.result)
            note("결과 링크", WorkoutLink.text(of: draft.resultLinks))
        }
    }

    private var exercise: some View {
        Text(draft.exercise).font(.headline)
    }

    @ViewBuilder
    private func note(_ title: String, _ text: String) -> some View {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            Text("\(title) \(text)").foregroundStyle(.secondary)
        }
    }

    /// 저장한 일정의 `progress(on:)`과 같은 기준으로 판단한다.
    private var progress: WorkoutProgress {
        switch draft.status {
        case .success: .success
        case .failure: .failure
        case .planned:
            if !draft.result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !draft.resultLinks.isEmpty {
                .completed
            } else if draft.date < today {
                .missed
            } else {
                .planned
            }
        }
    }
}
