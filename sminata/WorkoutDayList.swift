//

import SwiftUI

/// 캘린더에서 고른 날의 일정과 1RM.
struct WorkoutDayList: View {
    let day: Date
    let logs: [WorkoutLog]
    let records: [OneRepMax]
    @Binding var selection: WorkoutLog.ID?
    @Binding var checked: Set<WorkoutLog.ID>?
    let onDelete: ([WorkoutLog]) -> Void

    @State private var isAdding = false

    var body: some View {
        let storedDay = day.storedDay()
        let logs = logs.filter { $0.storedDay == storedDay }
        let records = records.filter { $0.storedDay == storedDay }
        List(selection: $selection) {
            Section {
                if logs.isEmpty {
                    Text("일정이 없습니다").foregroundStyle(.secondary)
                }
                ForEach(logs) { log in
                    CheckableWorkoutRow(log: log, checked: $checked)
                }
                .onDelete(perform: checked == nil ? { offsets in onDelete(offsets.map { logs[$0] }) } : nil)
                if checked == nil {
                    Button("일정 추가", systemImage: "plus") {
                        isAdding = true
                    }
                    .foregroundStyle(.tint)
                }
            } header: {
                CheckableSectionHeader(
                    title: day.formatted(.dateTime.year().month().day().weekday()), logs: logs, checked: $checked
                )
            }
            if !records.isEmpty {
                Section("1RM 달성") {
                    ForEach(records) { record in
                        LabeledContent(record.exercise) {
                            Text(record.load).monospacedDigit()
                        }
                        .selectionDisabled()
                    }
                }
            }
        }
        .sheet(isPresented: $isAdding) {
            WorkoutEditorView(date: day)
        }
    }
}
