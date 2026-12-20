//

import SwiftUI
import SwiftData

struct OneRepMaxHistoryView: View {
    @Environment(\.modelContext) private var modelContext

    let exercise: String
    /// 한 종목의 기록. 최신 달성일부터 정렬되어 있고 비어 있지 않다.
    let records: [OneRepMax]

    @State private var editing: OneRepMax?
    @State private var sharing: OneRepMax?
    @State private var deleting: OneRepMax?
    @State private var isDeleteFailed = false

    var body: some View {
        List {
            Section {
                GrowthChart(growth: Growth(records: records))
            }
            Section {
                PercentageTable(load: records[0].load)
            }
            Section("최신 기록") {
                row(records[0])
                let record = WidgetSnapshot(logs: [], records: records).records[0]
                if record.change != nil {
                    LabeledContent("직전 기록과 비교") {
                        RecordChange(record: record).monospacedDigit()
                    }
                }
            }
            if records.count > 1 {
                Section("이전 기록") {
                    ForEach(records.dropFirst()) { record in
                        row(record)
                    }
                }
            }
        }
        .readableWidth()
        .swipesBack()
        .navigationTitle(exercise)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .sheet(item: $editing) { record in
            OneRepMaxEditorView(record: record)
        }
        .sheet(item: $sharing) { record in
            PRCardView(card: PRCard(record: record, in: records))
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private func row(_ record: OneRepMax) -> some View {
        HStack(spacing: Spacing.large) {
            Button {
                editing = record
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        Text(record.load)
                            .font(.headline)
                        Text(record.date, format: .dateTime.year().month().day().weekday())
                            .foregroundStyle(.secondary)
                    }
                    .monospacedDigit()
                    Spacer()
                    Image(systemName: "pencil")
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("수정")
            .help("수정")
            Button("PR 카드", systemImage: "square.and.arrow.up") {
                sharing = record
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("PR 카드")
        }
        .swipeActions {
            Button("삭제", systemImage: "trash", role: .destructive) {
                delete(record)
            }
        }
        .contextMenu {
            Button("수정", systemImage: "pencil") {
                editing = record
            }
            Button("PR 카드", systemImage: "square.and.arrow.up") {
                sharing = record
            }
            Button("삭제", systemImage: "trash", role: .destructive) {
                deleting = record
            }
        }
        .confirmationDialog(
            "이 기록을 삭제할까요?",
            isPresented: Binding { deleting?.id == record.id } set: { if !$0 { deleting = nil } },
            titleVisibility: .visible
        ) {
            Button("삭제", role: .destructive) { delete(record) }
        }
    }

    private func delete(_ record: OneRepMax) {
        withAnimation {
            do {
                try modelContext.deleteAndSave([record])
            } catch {
                isDeleteFailed = true
            }
        }
    }
}
