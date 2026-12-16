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
    @Binding var showsCalendar: Bool
    /// 캘린더에서 고른 날.
    @Binding var day: Date
    /// 참이면 목록을 오늘 일정으로 옮긴 뒤 거짓으로 되돌린다.
    @Binding var scrollsToToday: Bool

    @State private var isAdding = false
    @State private var isExporting = false
    @State private var isBrowsingPrograms = false
    @State private var isDeleteFailed = false

    var body: some View {
        Group {
            if showsCalendar {
                calendar
            } else {
                list
            }
        }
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
            ToolbarItem {
                Button("내보내기", systemImage: "square.and.arrow.up") {
                    isExporting = true
                }
                .help("내보내기")
                .disabled(logs.isEmpty)
            }
            ToolbarItem(placement: .primaryAction) {
                Button("일정 추가", systemImage: "plus") {
                    isAdding = true
                }
                .help("일정 추가")
            }
        }
        .sheet(isPresented: $isAdding) {
            WorkoutEditorView(date: showsCalendar ? day : today)
        }
        .sheet(isPresented: $isExporting) {
            WorkoutExportView()
        }
        .sheet(isPresented: $isBrowsingPrograms) {
            ProgramLibraryView()
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

#if os(macOS)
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
        WorkoutDayList(day: day, logs: logs, records: records, selection: $selection, onDelete: delete)
    }

    @ViewBuilder
    private var list: some View {
        let todayPlans = logs.filter { $0.date == today && $0.progress(on: today) == .planned }
        let others = logs.filter { !todayPlans.contains($0) }
        ScrollViewReader { proxy in
            List(selection: $selection) {
                if !todayPlans.isEmpty {
                    Section("오늘 예정") { rows(todayPlans) }
                }
                ForEach(WorkoutLog.groupedByDay(others), id: \.date) { day in
                    Section {
                        rows(day.logs)
                    } header: {
                        Text(day.date, format: .dateTime.year().month().day().weekday())
                            .monospacedDigit()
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
            WorkoutRow(log: log)
        }
        .onDelete { offsets in
            delete(offsets.map { logs[$0] })
        }
    }

    private func delete(_ targets: [WorkoutLog]) {
        if targets.contains(where: { $0.id == selection }) {
            selection = nil
        }
        withAnimation {
            do {
                try modelContext.deleteAndSave(targets)
            } catch {
                isDeleteFailed = true
            }
        }
    }
}
