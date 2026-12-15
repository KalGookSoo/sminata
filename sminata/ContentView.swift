//

import SwiftUI
import SwiftData

struct ContentView: View {
    private enum Screen: CaseIterable {
        case workouts
        case oneRepMax
#if !os(macOS)
        case settings // Mac에서는 앱 메뉴의 설정 창으로 연다.
#endif

        var title: String {
            switch self {
            case .workouts: "기록"
            case .oneRepMax: "1RM"
#if !os(macOS)
            case .settings: "설정"
#endif
            }
        }

        var systemImage: String {
            switch self {
            case .workouts: "list.bullet"
            case .oneRepMax: "trophy"
#if !os(macOS)
            case .settings: "gearshape"
#endif
            }
        }
    }

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    // 화면 폭이 바뀌어 탭과 사이드바가 서로 바뀌어도 선택을 유지하도록 여기에 둔다.
    @State private var screen: Screen? = .workouts
    @State private var selectedLog: WorkoutLog.ID?
    @State private var selectedExercise: String?

    var body: some View {
        if horizontalSizeClass == .compact {
            TabView(selection: $screen) {
                ForEach(Screen.allCases, id: \.self) { screen in
                    Tab(screen.title, systemImage: screen.systemImage, value: Screen?.some(screen)) {
                        NavigationSplitView {
                            list(for: screen)
                        } detail: {
                            detail(for: screen)
                        }
                    }
                }
            }
        } else {
            NavigationSplitView {
                List(Screen.allCases, id: \.self, selection: $screen) { screen in
                    Label(screen.title, systemImage: screen.systemImage)
                }
                .navigationSplitViewColumnWidth(min: 140, ideal: 180)
            } content: {
                list(for: screen ?? .workouts)
                    .navigationSplitViewColumnWidth(min: 240, ideal: 320)
            } detail: {
                detail(for: screen ?? .workouts)
            }
        }
    }

    @ViewBuilder
    private func list(for screen: Screen) -> some View {
        switch screen {
        case .workouts: WorkoutListView(selection: $selectedLog)
        case .oneRepMax: OneRepMaxListView(selection: $selectedExercise)
#if !os(macOS)
        case .settings: SettingsView().navigationTitle("설정")
#endif
        }
    }

    @ViewBuilder
    private func detail(for screen: Screen) -> some View {
        switch screen {
        case .workouts: WorkoutSelectionView(selection: $selectedLog)
        case .oneRepMax: OneRepMaxSelectionView(selection: selectedExercise)
#if !os(macOS)
        case .settings: ContentUnavailableView("설정", systemImage: "gearshape")
#endif
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [WorkoutLog.self, OneRepMax.self], inMemory: true)
}
