//

import SwiftUI
import SwiftData

struct WorkoutListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]

    @Binding var selection: WorkoutLog.ID?
    @State private var isAdding = false
    @State private var isDeleteFailed = false

    var body: some View {
        List(selection: $selection) {
            ForEach(days, id: \.date) { day in
                Section {
                    ForEach(day.logs) { log in
                        WorkoutRow(log: log)
                    }
                    .onDelete { offsets in
                        delete(offsets.map { day.logs[$0] })
                    }
                } header: {
                    Text(day.date, format: .dateTime.year().month().day().weekday())
                        .monospacedDigit()
                }
            }
        }
        .navigationTitle("기록")
        .overlay {
            if logs.isEmpty {
                ContentUnavailableView("기록이 없습니다", systemImage: "square.and.pencil")
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("기록 추가", systemImage: "plus") {
                    isAdding = true
                }
            }
        }
        .sheet(isPresented: $isAdding) {
            WorkoutEditorView()
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private var days: [(date: Date, logs: [WorkoutLog])] {
        Dictionary(grouping: logs, by: \.date)
            .sorted { $0.key > $1.key }
            .map { (date: $0.key, logs: $0.value) }
    }

    private func delete(_ targets: [WorkoutLog]) {
        if targets.contains(where: { $0.id == selection }) {
            selection = nil
        }
        withAnimation {
            do {
                try modelContext.deleteAndSave(targets)
            } catch {
                isDeleteFailed = true
            }
        }
    }
}

/// 목록에서 선택한 기록의 상세. 선택한 기록이 없으면 안내를 보여 준다.
struct WorkoutSelectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var logs: [WorkoutLog]

    @Binding var selection: WorkoutLog.ID?
    @State private var isDeleteFailed = false

    var body: some View {
        Group {
            // 다른 기기에서 삭제된 기록을 참조하지 않도록 목록에서 다시 찾는다.
            if let log = logs.first(where: { $0.id == selection }) {
                NavigationStack {
                    WorkoutDetailView(log: log) { delete(log) }
                }
                .id(log.id)
            } else {
                ContentUnavailableView("기록을 선택하세요", systemImage: "list.bullet")
            }
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private func delete(_ log: WorkoutLog) {
        selection = nil
        withAnimation {
            do {
                try modelContext.deleteAndSave([log])
            } catch {
                isDeleteFailed = true
            }
        }
    }
}

private struct WorkoutRow: View {
    let log: WorkoutLog

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    exercise
                    Spacer()
                    StatusBadge(status: log.status)
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    exercise
                    StatusBadge(status: log.status)
                }
                // 긴 종목을 잘라내지 않고 줄을 바꾼다.
                .fixedSize(horizontal: false, vertical: true)
            }
            if !summary.isEmpty {
                Text(summary)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    private var exercise: some View {
        Text(log.exercise).font(.headline)
    }

    private var summary: String {
        [
            log.load,
            log.reps.isEmpty ? "" : "횟수 \(log.reps)",
            log.sets.isEmpty ? "" : "세트 \(log.sets)",
            log.method,
        ]
        .filter { !$0.isEmpty }
        .joined(separator: " · ")
    }
}
