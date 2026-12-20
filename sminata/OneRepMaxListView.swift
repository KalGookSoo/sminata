//

import SwiftUI
import SwiftData

struct OneRepMaxListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]

    @Binding var selection: String?
    @Binding var isAdding: Bool
    @State private var isSharing = false
    /// 방금 추가해 PR 카드를 제안할 기록.
    @State private var proposed: OneRepMax?
    @State private var isProposing = false
    @State private var sharing: OneRepMax?
    /// 기록이 여러 개라 한 번 더 확인할 종목.
    @State private var deleting: String?
    @State private var isDeleteFailed = false

    var body: some View {
        let groups = OneRepMax.groupedByExercise(records)
        List(selection: $selection) {
            if !logs.isEmpty {
                Section("꾸준함") {
                    ConsistencySummary(snapshot: WidgetSnapshot(logs: logs, records: []))
                        .selectionDisabled()
                }
            }
            Section {
                if groups.isEmpty && !logs.isEmpty {
                    Text("1RM 기록이 없습니다").foregroundStyle(.secondary)
                }
                ForEach(groups, id: \.exercise) { group in
                    OneRepMaxRow(exercise: group.exercise, latest: group.records[0])
                        .swipeActions {
                            deleteButton(group.exercise, group.records)
                        }
                        .contextMenu {
                            deleteButton(group.exercise, group.records)
                        }
                        .confirmationDialog(
                            "\(group.exercise) 기록 \(group.records.count)개를 모두 삭제할까요?",
                            isPresented: Binding { deleting == group.exercise } set: { if !$0 { deleting = nil } },
                            titleVisibility: .visible
                        ) {
                            Button("모두 삭제", role: .destructive) { delete(group.records) }
                        }
                }
            } header: {
                if !logs.isEmpty { Text("1RM") }
            }
        }
        .readableWidth()
        .screenTitle("성장")
        .navigationDestination(item: $selection) { exercise in
            if let group = groups.first(where: { $0.exercise == exercise }) {
                OneRepMaxHistoryView(exercise: group.exercise, records: group.records)
                    .id(group.exercise)
            }
        }
        .overlay {
            if groups.isEmpty && logs.isEmpty {
                ContentUnavailableView("1RM 기록이 없습니다", systemImage: "trophy")
            }
        }
        .toolbar {
            ToolbarItem {
                Button("공유", systemImage: "square.and.arrow.up") {
                    isSharing = true
                }
                .help("공유")
                .disabled(groups.isEmpty)
            }
            ToolbarItem(placement: .primaryAction) {
                Button("1RM 추가", systemImage: "plus") {
                    isAdding = true
                }
                .help("1RM 추가")
            }
        }
        // 마지막 기록을 삭제하거나 종목을 바꿔 묶음이 사라지면 목록으로 돌아간다.
        .onChange(of: groups.map(\.exercise)) { _, exercises in
            if let selection, !exercises.contains(selection) {
                self.selection = nil
            }
        }
        .sheet(isPresented: $isAdding) {
            isProposing = proposed != nil
        } content: {
            OneRepMaxEditorView { record in
                if (try? record.isLatest(in: modelContext)) == true { proposed = record }
            }
        }
        .alert("PR 카드를 만들까요?", isPresented: $isProposing, presenting: proposed) { record in
            Button("만들기") { sharing = record }
            Button("닫기", role: .cancel) {}
        } message: { record in
            Text("\(record.exercise) \(record.load) 기록을 이미지로 공유할 수 있습니다.")
        }
        .onChange(of: isProposing) { if !isProposing { proposed = nil } }
        .sheet(item: $sharing) { record in
            let group = groups.first { $0.records.contains { $0.id == record.id } }
            PRCardView(card: PRCard(record: record, in: group?.records ?? []))
        }
        .sheet(isPresented: $isSharing) {
            OneRepMaxShareView()
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private func deleteButton(_ exercise: String, _ records: [OneRepMax]) -> some View {
        // 확인을 기다리는 동안 줄이 사라지지 않도록 바로 지울 때만 destructive로 둔다.
        Button("삭제", systemImage: "trash", role: records.count > 1 ? nil : .destructive) {
            if records.count > 1 {
                deleting = exercise
            } else {
                delete(records)
            }
        }
        .tint(.red)
    }

    private func delete(_ records: [OneRepMax]) {
        withAnimation {
            do {
                try modelContext.deleteAndSave(records)
            } catch {
                isDeleteFailed = true
            }
        }
    }
}

/// 몇 주째 이어서 운동했는지, 이번 주 일정을 얼마나 마쳤는지.
private struct ConsistencySummary: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    let snapshot: WidgetSnapshot

    var body: some View {
        let week = snapshot.weekProgress(on: today, calendar: calendar)
        VStack(alignment: .leading, spacing: Spacing.medium) {
            // Label은 목록 안에서 아이콘을 강조색으로 칠하므로 직접 배치한다.
            HStack(spacing: Spacing.small) {
                Image(systemName: "flame.fill")
                    .accessibilityHidden(true)
                Text("\(snapshot.weekStreak(on: today, calendar: calendar))주 연속 운동")
            }
            .font(.headline)
            Text(snapshot.lastDoneText(on: today))
                .foregroundStyle(.secondary)
            ConsistencyHeatmap(snapshot: snapshot, date: today)
                // 스무 주와 일주일의 비율에 맞춰 칸을 정사각형에 가깝게 한다.
                .aspectRatio(20 / 7, contentMode: .fit)
                .frame(maxWidth: 400)
            LabeledContent("이번 주") {
                Text(week.total == 0 ? "일정 없음" : "\(week.total)개 중 \(week.done)개 마침")
            }
        }
        .monospacedDigit()
        .padding(.vertical, Spacing.small)
    }
}

private struct OneRepMaxRow: View {
    let exercise: String
    let latest: OneRepMax

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    title
                    Spacer()
                    load
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    title
                    load
                }
                // 긴 종목과 부하를 잘라내지 않고 줄을 바꾼다.
                .fixedSize(horizontal: false, vertical: true)
            }
            Text(latest.date, format: .dateTime.year().month().day())
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private var title: some View {
        Text(exercise).font(.headline)
    }

    private var load: some View {
        Text(latest.load).monospacedDigit()
    }
}
