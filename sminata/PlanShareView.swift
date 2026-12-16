//

import SwiftUI

/// 운동계획 파일에 들어갈 내용을 보내기 전에 확인하는 화면.
struct PlanShareView: View {
    @Environment(\.dismiss) private var dismiss

    let file: PlanFile

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("아래 내용이 그대로 전달됩니다. 결과와 상태는 넣지 않습니다. 보낸 뒤에는 되돌릴 수 없습니다.")
                        .foregroundStyle(.secondary)
                }
                ForEach(days, id: \.date) { day in
                    Section {
                        ForEach(day.plans) { plan in
                            PlanRow(plan: plan)
                        }
                    } header: {
                        Text(day.date, format: .dateTime.year().month().day().weekday())
                            .monospacedDigit()
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("운동계획 보내기")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ShareLink("보내기", item: file, preview: SharePreview("운동계획 \(file.plans.count)개"))
                        .help("보내기")
                }
            }
        }
#if os(macOS)
        .frame(minWidth: 420, minHeight: 520)
#endif
    }

    private var days: [(date: Date, plans: [PlanFile.Plan])] {
        Dictionary(grouping: file.plans) { $0.storedDay!.localDay() }
            .sorted { $0.key < $1.key }
            .map { (date: $0.key, plans: $0.value) }
    }
}
