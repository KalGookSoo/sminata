//

import Combine
import SwiftUI
import SwiftData

struct ContentView: View {
    enum Screen: CaseIterable {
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

#if !os(macOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#else
    @Environment(\.controlActiveState) private var controlActiveState
#endif
    @State private var screen = Screen.workouts
    @State private var selectedLog: WorkoutLog.ID?
    /// 내보내거나 삭제하려고 고른 일정. 선택 모드가 아니면 `nil`이다.
    @State private var checkedLogs: Set<WorkoutLog.ID>?
    @State private var selectedExercise: String?
    @State private var selectedTool = Tool.percentage
    @State private var selectedGrowthTab = GrowthTab.consistency
    @AppStorage("showsWorkoutCalendar") private var showsCalendar = false
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    /// 위젯에서 열어 목록을 오늘 일정으로 옮겨야 하는지.
    @State private var scrollsToToday = false
    @State private var isAddingWorkout = false
    @State private var isAddingOneRepMax = false
#if os(macOS)
    /// 메뉴에서 고른, 아직 열지 않은 화면.
    @State private var requestedLink: WidgetLink?
#endif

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
            .focusedSceneValue(\.isWindowKey, controlActiveState == .key)
            .focusedSceneValue(\.screen, $screen)
            .focusedSceneValue(\.requestedLink, $requestedLink)
            .onChange(of: requestedLink) {
                guard let link = requestedLink else { return }
                requestedLink = nil
                open(link)
            }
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
            .onChange(of: selectedDay) {
                selectedLog = nil
                checkedLogs = nil
            }
            .onChange(of: showsCalendar) { checkedLogs = nil }
            .onChange(of: screen) { checkedLogs = nil }
            .removesDuplicates()
            .updatesWidgets()
            .environment(\.today, today)
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
                today = Calendar.current.startOfDay(for: .now)
            }
    }

    private func open(_ url: URL) {
        if let link = WidgetLink(url: url) {
            open(link)
        } else {
            openPlan(url)
        }
    }

    private func open(_ link: WidgetLink) {
        checkedLogs = nil
        switch link {
        case .today:
            screen = .workouts
            selectedLog = nil
            selectedDay = today
            scrollsToToday = true
        case .day(let day):
            screen = .workouts
            selectedLog = nil
            showsCalendar = true
            selectedDay = day.localDay()
        case .workout(let id):
            screen = .workouts
            selectedLog = id
        case .exercise(let exercise):
            screen = .growth
            selectedGrowthTab = .oneRepMax
            selectedExercise = exercise
        case .addWorkout:
            screen = .workouts
            selectedLog = nil
            isAddingWorkout = true
        case .addOneRepMax:
            screen = .growth
            selectedGrowthTab = .oneRepMax
            selectedExercise = nil
            isAddingOneRepMax = true
        case .percentage:
            screen = .tools
            selectedTool = .percentage
        case .unit:
            screen = .tools
            selectedTool = .unit
        }
    }

    private func openPlan(_ url: URL) {
        do {
            if url.isFileURL {
                let file = try PlanFile(data: try Data(securityScoped: url))
                planImport = try PlanImport(file: file, context: modelContext)
            } else {
                var planImport = try PlanImport(file: PlanLink.file(from: url), context: modelContext)
                // 공식 프로그램의 날짜는 예시이고 링크는 나중에 열 수 있으므로, 지난 날짜로 시작하지 않게 한다.
                planImport.startDate = max(planImport.startDate, today)
                self.planImport = planImport
            }
        } catch {
            planError = error.localizedDescription
        }
    }

#if os(macOS)
    /// Mac의 기본 탭은 아이콘을 보여 주지 않으므로 도구 막대에 아이콘과 이름을 함께 둔다.
    private var tabs: some View {
        stack(of: screen)
            .id(screen)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: Spacing.small) {
                        ForEach(Screen.allCases, id: \.self, content: tabButton)
                    }
                }
            }
    }

    private func tabButton(_ screen: Screen) -> some View {
        let isSelected = screen == self.screen
        return Button {
            self.screen = screen
        } label: {
            Label(screen.title, systemImage: screen.systemImage)
                .labelStyle(.titleAndIcon)
                .fixedSize()
                .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .padding(.horizontal, Spacing.large)
                .padding(.vertical, Spacing.small)
                .background(.fill.secondary.opacity(isSelected ? 1 : 0), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
#else
    private var tabs: some View {
        TabView(selection: $screen) {
            ForEach(Screen.allCases, id: \.self) { screen in
                Tab(screen.title, systemImage: screen.systemImage, value: screen) {
                    stack(of: screen)
                        .environment(\.horizontalSizeClass, horizontalSizeClass)
                }
            }
        }
        // iPad의 위쪽 탭은 아이콘을 보여 주지 않으므로 iPhone과 같은 아래쪽 탭을 쓴다.
        .environment(\.horizontalSizeClass, .compact)
    }
#endif

    private func stack(of screen: Screen) -> some View {
        NavigationStack {
            content(of: screen)
        }
    }

    @ViewBuilder
    private func content(of screen: Screen) -> some View {
        switch screen {
        case .workouts:
            WorkoutListView(
                selection: $selectedLog,
                checked: $checkedLogs,
                showsCalendar: $showsCalendar,
                day: $selectedDay,
                scrollsToToday: $scrollsToToday,
                isAdding: $isAddingWorkout
            )
        case .growth:
            GrowthView(tab: $selectedGrowthTab, selection: $selectedExercise, isAdding: $isAddingOneRepMax)
        case .tools: ToolView(tool: $selectedTool)
        case .settings:
            SettingsView()
                .screenTitle(screen.title)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [WorkoutLog.self, OneRepMax.self], inMemory: true)
}
