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
#if os(macOS)
    @State private var isSharingText = false
#endif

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
#if os(macOS)
            Button("텍스트 공유", systemImage: "square.and.arrow.up") {
                isSharingText = true
            }
#else
            ShareLink("텍스트 공유", item: WorkoutLog.shareText(of: logs))
#endif
            Button("텍스트 복사", systemImage: "doc.on.doc") {
                Clipboard.text = WorkoutLog.shareText(of: logs)
            }
            Button("운동계획 보내기", systemImage: "doc") {
                isSharingPlan = true
            }
        }
        .help("내보내기")
#if os(macOS)
        .background(SharingPicker(isPresented: $isSharingText, text: WorkoutLog.shareText(of: logs)))
#endif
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

#if os(macOS)
/// Mac에서 시트 안의 메뉴에 둔 ShareLink는 공유 창을 시트 뒤의 창에 띄워 모든 항목이 눌리지 않는다.
/// 공유 창을 이 뷰에 붙여 시트 위에 띄운다.
private struct SharingPicker: NSViewRepresentable {
    @Binding var isPresented: Bool
    let text: String

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        guard isPresented else { return }
        DispatchQueue.main.async {
            isPresented = false
            NSSharingServicePicker(items: [text]).show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
        }
    }
}
#endif
