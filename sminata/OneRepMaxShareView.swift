//

import SwiftUI
import SwiftData

/// 텍스트로 공유할 1RM 기록을 하나 이상 고르는 화면.
struct OneRepMaxShareView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    @State private var selection: Set<OneRepMax.ID> = []

    var body: some View {
        NavigationStack {
            List(selection: $selection) {
                ForEach(OneRepMax.groupedByExercise(records), id: \.exercise) { group in
                    Section(group.exercise) {
                        ForEach(group.records) { record in
                            VStack(alignment: .leading, spacing: Spacing.small) {
                                Text(record.load)
                                    .font(.headline)
                                Text(record.date, format: .dateTime.year().month().day().weekday())
                                    .foregroundStyle(.secondary)
                            }
                            .monospacedDigit()
                        }
                    }
                }
            }
#if !os(macOS)
            .environment(\.editMode, .constant(.active))
#endif
            .navigationTitle(selection.isEmpty ? "공유할 기록 선택" : "\(selection.count)개 선택")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ShareLink("공유", item: OneRepMax.shareText(of: records.filter { selection.contains($0.id) }))
                        .help("공유")
                        .disabled(selection.isEmpty)
                }
            }
        }
#if os(macOS)
        .frame(minWidth: SheetSize.width, minHeight: SheetSize.height)
#endif
    }
}
