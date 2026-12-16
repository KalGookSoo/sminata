//

import SwiftUI
import SwiftData

@main
struct sminataApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(.shared)
        // 캘린더의 날짜 칸에 종목이 들어가는 크기. iPhone과 iPad에서는 쓰이지 않는다.
        .defaultSize(width: 1200, height: 800)
#if os(macOS)
        Settings {
            SettingsView()
                .frame(width: 420)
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
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
