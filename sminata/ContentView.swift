//

import Combine
import SwiftUI
import SwiftData

struct ContentView: View {
    private enum Screen: CaseIterable {
        case workouts
        case growth
        case tools
        case settings

        var title: String {
            switch self {
            case .workouts: "일정"
            case .growth: "성장"
            case .tools: "도구"
            case .settings: "설정"
            }
        }

        var systemImage: String {
            switch self {
            case .workouts: "list.bullet"
            case .growth: "chart.line.uptrend.xyaxis"
            case .tools: "function"
            case .settings: "gearshape"
            }
        }
    }

    @State private var screen = Screen.workouts
    @State private var selectedLog: WorkoutLog.ID?
    @State private var selectedExercise: String?
    @State private var selectedTool = Tool.percentage
    @AppStorage("showsWorkoutCalendar") private var showsCalendar = false
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    /// 위젯에서 열어 목록을 오늘 일정으로 옮겨야 하는지.
    @State private var scrollsToToday = false

    @Environment(\.modelContext) private var modelContext
    @State private var planImport: PlanImport?
    @State private var planError: String?
    @State private var today = Calendar.current.startOfDay(for: .now)

    var body: some View {
        tabs
            .onOpenURL(perform: open)
#if os(macOS)
            // 파일을 열 때마다 새 창이 생기지 않게 한다.
            .handlesExternalEvents(preferring: ["*"], allowing: ["*"])
#endif
            .sheet(item: $planImport) { planImport in
                PlanImportView(planImport: planImport)
            }
            .alert(
                "운동계획을 열지 못했습니다",
                isPresented: Binding { planError != nil } set: { if !$0 { planError = nil } },
                presenting: planError
            ) { _ in
            } message: { message in
                Text(message)
            }
            .onChange(of: selectedDay) { selectedLog = nil }
            .removesDuplicates()
            .schedulesWorkoutReminders()
            .updatesWidgets()
            .environment(\.today, today)
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
                today = Calendar.current.startOfDay(for: .now)
            }
    }

    private func open(_ url: URL) {
        guard let link = WidgetLink(url: url) else {
            openPlan(url)
            return
        }
        switch link {
        case .today:
            screen = .workouts
            selectedLog = nil
            selectedDay = today
            scrollsToToday = true
        case .exercise(let exercise):
            screen = .growth
            selectedExercise = exercise
        }
    }

    private func openPlan(_ url: URL) {
        do {
            let file = try PlanFile(data: try Data(securityScoped: url))
            planImport = try PlanImport(file: file, context: modelContext)
        } catch {
            planError = error.localizedDescription
        }
    }

    private var tabs: some View {
        TabView(selection: $screen) {
            ForEach(Screen.allCases, id: \.self) { screen in
                Tab(screen.title, systemImage: screen.systemImage, value: screen) {
                    NavigationStack {
                        content(of: screen)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func content(of screen: Screen) -> some View {
        switch screen {
        case .workouts:
            WorkoutListView(
                selection: $selectedLog,
                showsCalendar: $showsCalendar,
                day: $selectedDay,
                scrollsToToday: $scrollsToToday
            )
        case .growth: OneRepMaxListView(selection: $selectedExercise)
        case .tools: ToolView(tool: $selectedTool)
        case .settings:
            SettingsView()
                .readableWidth()
                .screenTitle(screen.title)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [WorkoutLog.self, OneRepMax.self], inMemory: true)
}
