//

import SwiftUI
import SwiftData

struct OneRepMaxListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    @Binding var selection: String?
    @State private var isAdding = false
    @State private var isSharing = false
    /// 방금 추가해 PR 카드를 제안할 기록.
    @State private var proposed: OneRepMax?
    @State private var isProposing = false
    @State private var sharing: OneRepMax?

    var body: some View {
        let groups = OneRepMax.groupedByExercise(records)
        List(selection: $selection) {
            ForEach(groups, id: \.exercise) { group in
                OneRepMaxRow(exercise: group.exercise, latest: group.records[0])
            }
        }
        .navigationTitle("성장")
        .overlay {
            if groups.isEmpty {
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
    }
}

/// 목록에서 선택한 종목의 이력. 선택한 종목이 없으면 안내를 보여 준다.
struct OneRepMaxSelectionView: View {
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    let selection: String?

    var body: some View {
        if let group = OneRepMax.groupedByExercise(records).first(where: { $0.exercise == selection }) {
            NavigationStack {
                OneRepMaxHistoryView(exercise: group.exercise, records: group.records)
            }
            .id(group.exercise)
        } else {
            ContentUnavailableView("종목을 선택하세요", systemImage: "chart.line.uptrend.xyaxis")
        }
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
