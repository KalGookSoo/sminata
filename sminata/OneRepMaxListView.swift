//

import SwiftUI
import SwiftData

struct OneRepMaxListView: View {
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    @Binding var selection: String?
    @State private var isAdding = false
    @State private var isSharing = false

    var body: some View {
        let groups = OneRepMax.groupedByExercise(records)
        List(selection: $selection) {
            ForEach(groups, id: \.exercise) { group in
                OneRepMaxRow(exercise: group.exercise, latest: group.records[0])
            }
        }
        .navigationTitle("1RM")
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
            OneRepMaxEditorView()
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
            ContentUnavailableView("종목을 선택하세요", systemImage: "trophy")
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
