//

import AppIntents
import SwiftUI
import SwiftData

@main
struct sminataApp: App {
    static let mainWindowID = "main"

    init() {
        // 위젯의 버튼이 앱을 화면 없이 실행할 때도 쓸 수 있게 먼저 등록한다.
        AppDependencyManager.shared.add(dependency: WorkoutRecorder { id, isSuccess in
            try await ModelContainer.shared.mainContext.record(id, isSuccess: isSuccess)
        })
#if os(macOS)
        AppCommands.refreshMenusBeforeShortcuts()
        NSScroller.alwaysUseOverlayStyle()
#endif
    }

    var body: some Scene {
        WindowGroup(id: Self.mainWindowID) {
            ContentView()
        }
        .modelContainer(.shared)
#if os(macOS)
        .defaultSize(width: 1280, height: 800)
        .commands { AppCommands() }
#endif
#if os(macOS)
        Settings {
            // 앱 정보로 들어가려면 이동 스택이 있어야 한다.
            NavigationStack {
                SettingsView()
            }
            .frame(width: SheetSize.width)
        }
        .modelContainer(.shared)
#endif
    }
}

extension ModelContainer {
    /// 앱 화면과 단축어가 함께 쓰는 저장소.
    static let shared: ModelContainer = {
        let schema = Schema([
            WorkoutLog.self,
            OneRepMax.self,
        ])
        // App Group이 있으면 SwiftData가 저장소 위치를 그쪽으로 바꿔 기존 기록을 찾지 못하므로, 앱의 저장소에 그대로 둔다.
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false, groupContainer: .none)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
