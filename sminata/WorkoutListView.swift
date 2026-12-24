//

import SwiftUI
import SwiftData

struct WorkoutListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.today) private var today
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    @Binding var selection: WorkoutLog.ID?
    @Binding var checking: WorkoutChecking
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
    @State private var focusedRow: WorkoutLog.ID?
    @State private var isBrowsingPrograms = false
    @State private var isConfirmingDelete = false
    @State private var isDeleteConfirmed = false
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
        .screenTitle("일정", isCompact: showsCalendar)
        .overlay {
            if logs.isEmpty && !showsCalendar {
                ContentUnavailableView("일정이 없습니다", systemImage: "square.and.pencil")
            }
        }
        .toolbar {
            ToolbarItem {
                Button("프로그램", systemImage: "books.vertical") {
                    isBrowsingPrograms = true
                }
                .help("프로그램")
            }
            ToolbarItem(placement: .primaryAction) {
                Button("일정 추가", systemImage: "plus") {
                    isAdding = true
                }
                .help("일정 추가")
            }
        }
        .workoutExportSheet($export) { checking.clear() }
        .sheet(isPresented: $isAdding) {
            WorkoutEditorView(date: showsCalendar ? day : today)
        }
        .sheet(isPresented: $isBrowsingPrograms) {
            ProgramLibraryView()
        }
        // 지운 일정이 확인 화면에서 먼저 사라지거나 실패 알림이 가려지지 않도록, 화면이 닫힌 뒤에 삭제한다.
        .sheet(isPresented: $isConfirmingDelete) {
            guard isDeleteConfirmed else { return }
            isDeleteConfirmed = false
            delete(checkedLogs)
        } content: {
            WorkoutDeleteView(logs: checkedLogs) { isDeleteConfirmed = true }
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    /// 화면에 보이지 않는 날의 일정도 넣고, 고른 뒤에 다른 기기에서 삭제된 일정은 뺀다.
    private var checkedLogs: [WorkoutLog] {
        logs.filter(checking.contains)
    }

    /// 캘린더의 날짜 칸에 적을, 운동일마다 고른 개수.
    private var checkedCounts: [Date: Int] {
        Dictionary(grouping: checkedLogs, by: \.storedDay).mapValues(\.count)
    }

    /// 공유 창이 붙어 있는 뷰이므로 고른 일정이 없어도 없애지 않는다.
    private var checkingBar: some View {
        let checkedLogs = checkedLogs
        return VStack(spacing: 0) {
            if !checkedLogs.isEmpty {
                CheckingBar(logs: checkedLogs, exportButton: exportButton(checkedLogs)) {
                    checking.clear()
                } onDelete: {
                    isConfirmingDelete = true
                }
                .checkingBarStyle()
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.25), value: checkedLogs.isEmpty)
    }

    private func exportButton(_ logs: [WorkoutLog]) -> some View {
#if os(macOS)
        WorkoutExportButton(logs: logs, export: $export, sharingItems: $sharingItems) { checking.clear() }
#else
        WorkoutExportButton(logs: logs, export: $export) { checking.clear() }
#endif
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
            checkingBar
                .frame(maxWidth: .infinity)
                .background(SharingPicker(items: $sharingItems))
        }
    }

    /// 월간 캘린더와 고른 날의 일정. 날짜 칸에 종목이 들어가도록 창을 이보다 작게 줄일 수 없다.
    private var calendar: some View {
        HStack(spacing: 0) {
            WorkoutMonthView(logs: logs, records: records, checkedCounts: checkedCounts, day: $day)
                .frame(minWidth: 700, maxWidth: .infinity, minHeight: 600, maxHeight: .infinity)
            Divider()
            dayList.frame(width: 320)
        }
    }
#else
    private var content: some View {
        mainView.safeAreaBar(edge: .bottom) { checkingBar }
    }

    /// 고른 날의 일정은 iPhone에서 캘린더 아래에, iPad에서 옆에 보여 준다.
    @ViewBuilder
    private var calendar: some View {
        if horizontalSizeClass == .compact {
            VStack(spacing: 0) {
                WorkoutCalendarView(logs: logs, records: records, checkedCounts: checkedCounts, day: $day, isCollapsible: true)
                dayList
            }
        } else {
            HStack(spacing: 0) {
                ScrollView {
                    WorkoutCalendarView(logs: logs, records: records, checkedCounts: checkedCounts, day: $day, isCollapsible: false)
                }
                .background(Color(.systemGroupedBackground))
                Divider()
                dayList
            }
        }
    }
#endif

    private var dayList: some View {
        WorkoutDayList(
            day: day,
            logs: logs,
            records: records,
            selection: $selection,
            isChecking: !checkedLogs.isEmpty,
            checking: $checking,
            onDelete: delete
        )
    }

    @ViewBuilder
    private var list: some View {
        let todayPlans = logs.filter { $0.date == today && $0.progress(on: today) == .planned }
        let others = logs.filter { !todayPlans.contains($0) }
        let days = WorkoutLog.groupedByDay(others)
        let order = (todayPlans + days.flatMap(\.logs)).map(\.id)
        let isChecking = !checkedLogs.isEmpty
        ScrollViewReader { proxy in
            List {
                if !todayPlans.isEmpty {
                    Section {
                        rows(todayPlans, order: order)
                    } header: {
                        CheckableSectionHeader(
                            title: "오늘 예정", logs: todayPlans, isChecking: isChecking, checking: $checking
                        )
                    }
                }
                ForEach(days, id: \.date) { day in
                    Section {
                        rows(day.logs, order: order)
                    } header: {
                        CheckableSectionHeader(
                            title: day.date.formatted(.dateTime.year().month().day().weekday()),
                            logs: day.logs,
                            isChecking: isChecking,
                            checking: $checking
                        )
                    }
                }
            }
            .readableWidth()
            .rowKeyboard(
                isEnabled: selection == nil, order: order, focusedRow: $focusedRow, checking: $checking
            ) {
                selection = $0
            }
            .onChange(of: scrollsToToday, initial: true) {
                guard scrollsToToday else { return }
                scrollsToToday = false
                if let log = todayPlans.first ?? logs.first(where: { $0.date == today }) {
                    proxy.scrollTo(log.id, anchor: .top)
                }
            }
        }
    }

    private func rows(_ logs: [WorkoutLog], order: [WorkoutLog.ID]) -> some View {
        ForEach(logs) { log in
            CheckableWorkoutRow(log: log, isFocused: focusedRow == log.id, order: order, checking: $checking) {
                selection = log.id
            }
        }
        .onDelete { offsets in delete(offsets.map { logs[$0] }) }
    }

    private func delete(_ targets: [WorkoutLog]) {
        if targets.contains(where: { $0.id == selection }) {
            selection = nil
        }
        let ids = targets.map(\.id)
        withAnimation {
            do {
                try modelContext.deleteAndSave(targets)
                checking.remove(ids)
            } catch {
                isDeleteFailed = true
            }
        }
    }
}
