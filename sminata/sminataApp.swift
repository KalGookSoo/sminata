//

import SwiftUI
import SwiftData

@main
struct sminataApp: App {
    var sharedModelContainer: ModelContainer = {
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

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
#if os(macOS)
        Settings {
            SettingsView()
                .frame(width: 420)
        }
        .modelContainer(sharedModelContainer)
#endif
    }
}
