//

import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    let log: WorkoutLog
    let onDelete: () -> Void

    @State private var isEditing = false
    @State private var isCopying = false
    @State private var isConfirmingDelete = false

    var body: some View {
        Form {
            Section {
                LabeledContent("운동일") {
                    Text(log.date, format: .dateTime.year().month().day().weekday())
                        .monospacedDigit()
                }
                row("종목", log.exercise)
                LabeledContent("상태") {
                    StatusBadge(status: log.status)
                }
            }
            if ![log.load, log.reps, log.sets, log.method].allSatisfy(\.isEmpty) {
                Section {
                    row("부하", log.load)
                    row("횟수", log.reps)
                    row("세트 수", log.sets)
                    row("운동 방식", log.method)
                }
            }
            if !log.plan.isEmpty {
                Section("계획") { Text(log.plan) }
            }
            if !log.result.isEmpty {
                Section("결과") { Text(log.result) }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(log.exercise)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .toolbar {
            ToolbarItem {
                Button("삭제", systemImage: "trash", role: .destructive) {
                    isConfirmingDelete = true
                }
                .help("삭제")
                .confirmationDialog("이 기록을 삭제할까요?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                    Button("삭제", role: .destructive, action: onDelete)
                }
            }
            ToolbarItem {
                WorkoutExportMenu(logs: [log])
            }
            ToolbarItem {
                Button("복사해 새 기록 작성", systemImage: "plus.square.on.square") {
                    isCopying = true
                }
                .help("복사해 새 기록 작성")
            }
            ToolbarItem {
                Button("수정", systemImage: "pencil") {
                    isEditing = true
                }
                .help("수정")
            }
        }
        .sheet(isPresented: $isEditing) {
            WorkoutEditorView(log: log)
        }
        .sheet(isPresented: $isCopying) {
            WorkoutEditorView(copying: log)
        }
    }

    @ViewBuilder
    private func row(_ title: String, _ value: String) -> some View {
        if !value.isEmpty {
            LabeledContent(title) {
                Text(value).monospacedDigit()
            }
        }
    }
}
