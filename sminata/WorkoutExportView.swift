//

import SwiftUI
import SwiftData

/// 내보낼 기록을 하나 이상 고르는 화면.
struct WorkoutExportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]

    @State private var selection: Set<WorkoutLog.ID> = []

    var body: some View {
        NavigationStack {
            List(selection: $selection) {
                ForEach(WorkoutLog.groupedByDay(logs), id: \.date) { day in
                    Section {
                        ForEach(day.logs) { log in
                            WorkoutRow(log: log)
                        }
                    } header: {
                        Text(day.date, format: .dateTime.year().month().day().weekday())
                            .monospacedDigit()
                    }
                }
            }
#if !os(macOS)
            .environment(\.editMode, .constant(.active))
#endif
            .navigationTitle(selection.isEmpty ? "내보낼 일정 선택" : "\(selection.count)개 선택")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    WorkoutExportMenu(logs: logs.filter { selection.contains($0.id) })
                        .disabled(selection.isEmpty)
                }
            }
        }
#if os(macOS)
        .frame(minWidth: SheetSize.width, minHeight: SheetSize.height)
#endif
    }
}

/// 고른 기록을 보낼 곳을 정하는 메뉴.
struct WorkoutExportMenu: View {
    let logs: [WorkoutLog]

    @State private var isSharingPlan = false
    @State private var eventKitTarget: EventKitTarget?
    @State private var isExportingToHealth = false

    var body: some View {
        Menu("내보내기", systemImage: "square.and.arrow.up") {
            ForEach(EventKitTarget.allCases) { target in
                Button(target.title, systemImage: target.systemImage) {
                    eventKitTarget = target
                }
            }
            if HealthExporter.isAvailable {
                Button("건강", systemImage: "heart") {
                    isExportingToHealth = true
                }
            }
            ShareLink("텍스트 공유", item: WorkoutLog.shareText(of: logs))
            Button("운동계획 보내기", systemImage: "doc") {
                isSharingPlan = true
            }
        }
        .help("내보내기")
        .sheet(isPresented: $isSharingPlan) {
            PlanShareView(file: PlanFile(logs: logs))
        }
        .sheet(isPresented: $isExportingToHealth) {
            HealthExportView(date: logs.map(\.date).max() ?? .now)
        }
        .sheet(item: $eventKitTarget) { target in
            EventKitExportView(target: target, logs: logs)
        }
    }
}
