//

import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.today) private var today

    let log: WorkoutLog
    let onDelete: () -> Void

    @State private var isEnteringResult = false
    @State private var isSaveFailed = false
    @State private var isEditing = false
    @State private var isCopying = false
    @State private var isConfirmingDelete = false

    var body: some View {
        let progress = log.progress(on: today)
        Form {
            Section {
                LabeledContent("운동일") {
                    Text(log.date, format: .dateTime.year().month().day().weekday())
                        .monospacedDigit()
                }
                row("종목", log.exercise)
                LabeledContent("상태") {
                    StatusBadge(progress: progress)
                }
            }
            if progress.isPending {
                Section {
                    Button("결과 입력", systemImage: "square.and.pencil") {
                        isEnteringResult = true
                    }
                    if progress == .missed {
                        Button("오늘로 옮기기", systemImage: "calendar") {
                            update { $0.date = today }
                        }
                        Button("건너뛰기", systemImage: "forward") {
                            update { $0.status = .skipped }
                        }
                    }
                } footer: {
                    if progress == .missed {
                        Text("운동일이 지났지만 결과가 없습니다.")
                    }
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
            // 수행한 일정은 결과를, 아직 수행하지 않은 일정은 계획을 먼저 크게 보여 준다.
            if progress.isDone {
                note("결과", log.result, isEmphasized: true)
                note("계획", log.plan, isEmphasized: false)
            } else {
                note("계획", log.plan, isEmphasized: true)
                note("결과", log.result, isEmphasized: false)
            }
        }
        .formStyle(.grouped)
        .readableWidth()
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
                .confirmationDialog("이 일정을 삭제할까요?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                    Button("삭제", role: .destructive, action: onDelete)
                }
            }
            ToolbarItem {
                WorkoutExportMenu(logs: [log])
            }
            ToolbarItem {
                Button("복사해 새 일정 작성", systemImage: "plus.square.on.square") {
                    isCopying = true
                }
                .help("복사해 새 일정 작성")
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
        .sheet(isPresented: $isEnteringResult) {
            WorkoutResultView(log: log)
        }
        .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
    }

    private func update(_ change: (WorkoutLog) -> Void) {
        change(log)
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            isSaveFailed = true
        }
    }

    @ViewBuilder
    private func note(_ title: String, _ text: String, isEmphasized: Bool) -> some View {
        if !text.isEmpty {
            Section(title) {
                Text(text)
                    .font(isEmphasized ? .title3 : .body)
                    .foregroundStyle(isEmphasized ? .primary : .secondary)
            }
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
