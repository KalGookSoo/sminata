//

import SwiftUI
import SwiftData

struct WorkoutListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.today) private var today
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    @Binding var selection: WorkoutLog.ID?
    /// 선택 모드에서 고른 일정. 선택 모드가 아니면 `nil`이다.
    @Binding var checked: Set<WorkoutLog.ID>?
    @Binding var showsCalendar: Bool
    /// 캘린더에서 고른 날.
    @Binding var day: Date
    /// 참이면 목록을 오늘 일정으로 옮긴 뒤 거짓으로 되돌린다.
    @Binding var scrollsToToday: Bool
    @Binding var isAdding: Bool

    @State private var export: WorkoutExport?
#if os(macOS)
    @State private var sharingItems: [Any]?
#endif
    @State private var isConfirmingDelete = false
    @State private var isBrowsingPrograms = false
    @State private var isDeleteFailed = false

    var body: some View {
        content
        .topTabs("보기", selection: $showsCalendar) {
            Text("목록").tag(false)
            Text("캘린더").tag(true)
        }
        .navigationDestination(item: $selection) { id in
            // 다른 기기에서 삭제된 기록을 참조하지 않도록 목록에서 다시 찾는다.
            if let log = logs.first(where: { $0.id == id }) {
                WorkoutDetailView(log: log) { delete([log]) }
                    .id(log.id)
            }
        }
        .screenTitle(checked == nil ? "일정" : "일정 선택", isCompact: showsCalendar)
        .overlay {
            if logs.isEmpty && !showsCalendar {
                ContentUnavailableView("일정이 없습니다", systemImage: "square.and.pencil")
            }
        }
        .toolbar {
            if checked == nil {
                ToolbarItem {
                    Button("프로그램", systemImage: "books.vertical") {
                        isBrowsingPrograms = true
                    }
                    .help("프로그램")
                }
                ToolbarItem {
                    Button("선택", systemImage: "checkmark.circle") {
                        checked = []
                    }
                    .help("선택")
                    .disabled(visibleLogs.isEmpty)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("일정 추가", systemImage: "plus") {
                        isAdding = true
                    }
                    .help("일정 추가")
                }
            } else {
                ToolbarItem(placement: .primaryAction) {
                    Button("취소") { checked = nil }
                }
            }
        }
#if !os(macOS)
        .toolbar {
            if !checkedLogs.isEmpty {
                ToolbarItem(placement: .bottomBar) { exportButton }
                ToolbarSpacer(.flexible, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) { checkedCount }
                ToolbarSpacer(.flexible, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) { deleteButton }
            }
        }
        .toolbar(checkedLogs.isEmpty ? .automatic : .hidden, for: .tabBar)
#endif
        .workoutExportSheet($export) { checked = nil }
        .sheet(isPresented: $isAdding) {
            WorkoutEditorView(date: showsCalendar ? day : today)
        }
        .sheet(isPresented: $isBrowsingPrograms) {
            ProgramLibraryView()
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    /// 지금 화면에서 고를 수 있는 일정.
    private var visibleLogs: [WorkoutLog] {
        guard showsCalendar else { return logs }
        let storedDay = day.storedDay()
        return logs.filter { $0.storedDay == storedDay }
    }

    /// 고른 뒤에 다른 기기에서 삭제되거나 날짜가 바뀌어 보이지 않는 일정은 뺀다.
    private var checkedLogs: [WorkoutLog] {
        guard let checked else { return [] }
        return visibleLogs.filter { checked.contains($0.id) }
    }

    private var exportButton: some View {
#if os(macOS)
        WorkoutExportButton(logs: checkedLogs, export: $export, sharingItems: $sharingItems) { checked = nil }
#else
        WorkoutExportButton(logs: checkedLogs, export: $export) { checked = nil }
#endif
    }

    private var checkedCount: some View {
        Text("\(checkedLogs.count)개 선택")
            .monospacedDigit()
            .fixedSize()
    }

    private var deleteButton: some View {
        Button("삭제", systemImage: "trash", role: .destructive) {
            isConfirmingDelete = true
        }
        .help("삭제")
        .confirmationDialog(
            "일정 \(checkedLogs.count)개를 삭제할까요?", isPresented: $isConfirmingDelete, titleVisibility: .visible
        ) {
            Button("삭제", role: .destructive) { delete(checkedLogs) }
        }
    }

    @ViewBuilder
    private var mainView: some View {
        if showsCalendar {
            calendar
        } else {
            list
        }
    }

#if os(macOS)
    private var content: some View {
        VStack(spacing: 0) {
            mainView
            // 공유 창이 붙어 있는 뷰이므로 고른 일정이 없어도 없애지 않는다.
            VStack(spacing: 0) {
                if !checkedLogs.isEmpty {
                    Divider()
                    HStack {
                        exportButton.fixedSize()
                        Spacer()
                        checkedCount
                        Spacer()
                        deleteButton
                    }
                    .padding(Spacing.large)
                    .readableWidth()
                }
            }
            .background(SharingPicker(items: $sharingItems))
        }
    }

    /// 월간 캘린더와 고른 날의 일정. 날짜 칸에 종목이 들어가도록 창을 이보다 작게 줄일 수 없다.
    private var calendar: some View {
        HStack(spacing: 0) {
            WorkoutMonthView(logs: logs, records: records, day: $day)
                .frame(minWidth: 700, maxWidth: .infinity, minHeight: 600, maxHeight: .infinity)
            Divider()
            dayList.frame(width: 320)
        }
    }
#else
    private var content: some View { mainView }

    /// 고른 날의 일정은 iPhone에서 캘린더 아래에, iPad에서 옆에 보여 준다.
    @ViewBuilder
    private var calendar: some View {
        if horizontalSizeClass == .compact {
            VStack(spacing: 0) {
                WorkoutCalendarView(logs: logs, records: records, day: $day, isCollapsible: true)
                dayList
            }
        } else {
            HStack(spacing: 0) {
                ScrollView {
                    WorkoutCalendarView(logs: logs, records: records, day: $day, isCollapsible: false)
                }
                .background(Color(.systemGroupedBackground))
                Divider()
                dayList
            }
        }
    }
#endif

    private var dayList: some View {
        WorkoutDayList(day: day, logs: logs, records: records, selection: $selection, checked: $checked, onDelete: delete)
    }

    @ViewBuilder
    private var list: some View {
        let todayPlans = logs.filter { $0.date == today && $0.progress(on: today) == .planned }
        let others = logs.filter { !todayPlans.contains($0) }
        ScrollViewReader { proxy in
            List(selection: $selection) {
                if !todayPlans.isEmpty {
                    Section {
                        rows(todayPlans)
                    } header: {
                        CheckableSectionHeader(title: "오늘 예정", logs: todayPlans, checked: $checked)
                    }
                }
                ForEach(WorkoutLog.groupedByDay(others), id: \.date) { day in
                    Section {
                        rows(day.logs)
                    } header: {
                        CheckableSectionHeader(
                            title: day.date.formatted(.dateTime.year().month().day().weekday()),
                            logs: day.logs,
                            checked: $checked
                        )
                    }
                }
            }
            .readableWidth()
            .onChange(of: scrollsToToday, initial: true) {
                guard scrollsToToday else { return }
                scrollsToToday = false
                if let log = todayPlans.first ?? logs.first(where: { $0.date == today }) {
                    proxy.scrollTo(log.id, anchor: .top)
                }
            }
        }
    }

    private func rows(_ logs: [WorkoutLog]) -> some View {
        ForEach(logs) { log in
            CheckableWorkoutRow(log: log, checked: $checked)
        }
        .onDelete(perform: checked == nil ? { offsets in delete(offsets.map { logs[$0] }) } : nil)
    }

    private func delete(_ targets: [WorkoutLog]) {
        if targets.contains(where: { $0.id == selection }) {
            selection = nil
        }
        withAnimation {
            do {
                try modelContext.deleteAndSave(targets)
                checked = nil
            } catch {
                isDeleteFailed = true
            }
        }
    }
}
