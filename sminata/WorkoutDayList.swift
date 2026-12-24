//

import SwiftUI

/// 캘린더에서 고른 날의 일정과 1RM.
struct WorkoutDayList: View {
    let day: Date
    let logs: [WorkoutLog]
    let records: [OneRepMax]
    @Binding var selection: WorkoutLog.ID?
    /// 고른 일정이 하나라도 있는지. 다른 날에서 고른 일정도 센다.
    let isChecking: Bool
    @Binding var checking: WorkoutChecking
    let onDelete: ([WorkoutLog]) -> Void

    @State private var focusedRow: WorkoutLog.ID?
    @State private var isAdding = false

    var body: some View {
        let storedDay = day.storedDay()
        let logs = logs.filter { $0.storedDay == storedDay }
        let records = records.filter { $0.storedDay == storedDay }
        let order = logs.map(\.id)
        List {
            Section {
                if logs.isEmpty {
                    Text("일정이 없습니다").foregroundStyle(.secondary)
                }
                ForEach(logs) { log in
                    CheckableWorkoutRow(
                        log: log, isFocused: focusedRow == log.id, order: order, checking: $checking
                    ) {
                        selection = log.id
                    }
                }
                .onDelete { offsets in onDelete(offsets.map { logs[$0] }) }
                Button("일정 추가", systemImage: "plus") {
                    isAdding = true
                }
                .rowButtonStyle()
            } header: {
                CheckableSectionHeader(
                    title: day.formatted(.dateTime.year().month().day().weekday()),
                    logs: logs,
                    isChecking: isChecking,
                    checking: $checking
                )
            }
            if !records.isEmpty {
                Section("1RM 달성") {
                    ForEach(records) { record in
                        LabeledContent(record.exercise) {
                            Text(record.load).monospacedDigit()
                        }
                    }
                }
            }
        }
        .rowKeyboard(
            isEnabled: selection == nil, order: order, focusedRow: $focusedRow, checking: $checking
        ) {
            selection = $0
        }
        .sheet(isPresented: $isAdding) {
            WorkoutEditorView(date: day)
        }
    }
}
