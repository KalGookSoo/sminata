//

import Combine
import SwiftUI
import SwiftData

struct ContentView: View {
    private enum Screen: CaseIterable {
        case workouts
        case growth
        case tools
#if !os(macOS)
        case settings // Mac에서는 앱 메뉴의 설정 창으로 연다.
#endif

        var title: String {
            switch self {
            case .workouts: "일정"
            case .growth: "성장"
            case .tools: "도구"
#if !os(macOS)
            case .settings: "설정"
#endif
            }
        }

        var systemImage: String {
            switch self {
            case .workouts: "list.bullet"
            case .growth: "chart.line.uptrend.xyaxis"
            case .tools: "function"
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
    @State private var selectedTool: Tool?
    @AppStorage("showsWorkoutCalendar") private var showsCalendar = false
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    /// 위젯에서 열어 목록을 오늘 일정으로 옮겨야 하는지.
    @State private var scrollsToToday = false

    @Environment(\.modelContext) private var modelContext
    @State private var planImport: PlanImport?
    @State private var planError: String?
    @State private var today = Calendar.current.startOfDay(for: .now)

    var body: some View {
        navigation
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

    @ViewBuilder
    private var navigation: some View {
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
#if os(macOS)
            if showsCalendar && (screen ?? .workouts) == .workouts {
                // Mac의 캘린더는 목록 칸에 넣지 않고 사이드바를 뺀 너비를 모두 쓴다.
                NavigationSplitView {
                    sidebar
                } detail: {
                    NavigationStack {
                        list(for: .workouts)
                    }
                }
            } else {
                columns
            }
#else
            columns
#endif
        }
    }

    private var sidebar: some View {
        List(Screen.allCases, id: \.self, selection: $screen) { screen in
            Label(screen.title, systemImage: screen.systemImage)
        }
        .navigationSplitViewColumnWidth(min: 140, ideal: 180)
    }

    private var columns: some View {
        NavigationSplitView {
            sidebar
        } content: {
            list(for: screen ?? .workouts)
                .navigationSplitViewColumnWidth(min: showsCalendar ? 320 : 240, ideal: 320)
        } detail: {
            detail(for: screen ?? .workouts)
        }
    }

    @ViewBuilder
    private func list(for screen: Screen) -> some View {
        switch screen {
        case .workouts:
            WorkoutListView(
                selection: $selectedLog,
                showsCalendar: $showsCalendar,
                day: $selectedDay,
                scrollsToToday: $scrollsToToday,
                showsDayList: horizontalSizeClass == .compact
            )
        case .growth: OneRepMaxListView(selection: $selectedExercise)
        case .tools: ToolListView(selection: $selectedTool)
#if !os(macOS)
        case .settings: SettingsView().navigationTitle("설정")
#endif
        }
    }

    @ViewBuilder
    private func detail(for screen: Screen) -> some View {
        switch screen {
        case .workouts:
            WorkoutSelectionView(
                selection: $selectedLog,
                day: showsCalendar && horizontalSizeClass != .compact ? selectedDay : nil
            )
        case .growth: OneRepMaxSelectionView(selection: selectedExercise)
        case .tools: ToolSelectionView(selection: selectedTool)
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
