//

import SwiftUI
import SwiftData

/// 내보낼 곳과 고른 기록. 내보내는 도중에 선택이 바뀌어도 처음 고른 기록을 보낸다.
struct WorkoutExport: Identifiable {
    enum Destination {
        case eventKit(EventKitTarget)
        case health
        case plan
    }

    let id = UUID()
    let destination: Destination
    let logs: [WorkoutLog]
}

/// 고른 기록을 보낼 곳을 정하는 메뉴와 거기서 여는 화면.
struct WorkoutExportMenu: View {
    let logs: [WorkoutLog]

    @State private var export: WorkoutExport?
#if os(macOS)
    @State private var sharingItems: [Any]?
#endif

    var body: some View {
#if os(macOS)
        WorkoutExportButton(logs: logs, export: $export, sharingItems: $sharingItems)
            .background(SharingPicker(items: $sharingItems))
            .workoutExportSheet($export)
#else
        WorkoutExportButton(logs: logs, export: $export)
            .workoutExportSheet($export)
#endif
    }
}

/// 보낼 곳을 고르는 메뉴. 메뉴가 사라져도 내보내던 화면이 닫히지 않도록, 고른 곳은 바깥에서 연다.
struct WorkoutExportButton: View {
    let logs: [WorkoutLog]
    @Binding var export: WorkoutExport?
#if os(macOS)
    @Binding var sharingItems: [Any]?
#endif
    var onCopy: () -> Void = {}

    var body: some View {
        Menu("내보내기", systemImage: "square.and.arrow.up") {
            ForEach(EventKitTarget.allCases) { target in
                Button(target.title, systemImage: target.systemImage) {
                    export = WorkoutExport(destination: .eventKit(target), logs: logs)
                }
            }
            if HealthExporter.isAvailable {
                Button("Apple 건강", systemImage: "heart.fill") {
                    export = WorkoutExport(destination: .health, logs: logs)
                }
            }
#if os(macOS)
            Button("텍스트 공유", systemImage: "square.and.arrow.up") {
                sharingItems = [WorkoutLog.shareText(of: logs)]
            }
#else
            ShareLink("텍스트 공유", item: WorkoutLog.shareText(of: logs))
#endif
            Button("텍스트 복사", systemImage: "doc.on.doc") {
                Clipboard.text = WorkoutLog.shareText(of: logs)
                onCopy()
            }
            Button("운동계획 보내기", systemImage: "doc") {
                export = WorkoutExport(destination: .plan, logs: logs)
            }
        }
        .help("내보내기")
    }
}

extension View {
    /// `onExported`는 내보내기를 마쳤을 때만 부른다. 운동계획은 실제로 보냈는지 알 수 없어 부르지 않는다.
    func workoutExportSheet(_ export: Binding<WorkoutExport?>, onExported: @escaping () -> Void = {}) -> some View {
        sheet(item: export) { export in
            // 내보내는 도중에 다른 기기에서 삭제된 기록은 뺀다.
            let logs = export.logs.filter { !$0.isDeleted && $0.modelContext != nil }
            switch export.destination {
            case .eventKit(let target):
                EventKitExportView(target: target, logs: logs, onExported: onExported)
            case .health:
                HealthExportView(date: logs.map(\.date).max() ?? .now, onExported: onExported)
            case .plan:
                PlanShareView(file: PlanFile(logs: logs))
            }
        }
    }
}
