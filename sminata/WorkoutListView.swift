//

import SwiftUI
import SwiftData

struct WorkoutListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.today) private var today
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
    /// 고른 날의 일정을 캘린더 아래에 보여 줄지. 넓은 화면에서는 옆 칸에 보여 준다.
    let showsDayList: Bool

    @State private var isAdding = false
    @State private var isExporting = false
    @State private var isBrowsingPrograms = false
    @State private var isDeleteFailed = false

    var body: some View {
        Group {
            if !showsCalendar {
                list
            } else if showsDayList {
                VStack(spacing: 0) {
                    calendar
                    WorkoutDayList(day: day, logs: logs, records: records, selection: $selection, onDelete: delete)
                }
            } else {
#if os(macOS)
                monthAndDay
#else
                ScrollView { calendar }
#endif
            }
        }
        .safeAreaBar(edge: .top) {
            Picker("보기", selection: $showsCalendar) {
                Text("목록").tag(false)
                Text("캘린더").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
#if os(macOS)
            .frame(maxWidth: 320)
#endif
            .padding(.horizontal, Spacing.large)
            .padding(.bottom, Spacing.medium)
        }
        .navigationTitle("일정")
#if os(iOS)
        .navigationBarTitleDisplayMode(showsCalendar ? .inline : .automatic)
#endif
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

    private var calendar: some View {
        WorkoutCalendarView(logs: logs, records: records, day: $day, isCollapsible: showsDayList)
    }

#if os(macOS)
    /// 월간 캘린더와 고른 날의 일정. 날짜 칸에 종목이 들어가도록 창을 이보다 작게 줄일 수 없다.
    private var monthAndDay: some View {
        HStack(spacing: 0) {
            WorkoutMonthView(logs: logs, records: records, day: $day)
                .frame(minWidth: 700, maxWidth: .infinity, minHeight: 600, maxHeight: .infinity)
            Divider()
            WorkoutDayList(day: day, logs: logs, records: records, selection: $selection, onDelete: delete)
                .frame(width: 320)
        }
        .navigationDestination(item: $selection) { id in
            if let log = logs.first(where: { $0.id == id }) {
                WorkoutDetailView(log: log) { delete([log]) }
            }
        }
    }
#endif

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

/// 목록에서 선택한 기록의 상세. 선택한 기록이 없으면 안내를, 캘린더에서는 고른 날의 일정을 보여 준다.
struct WorkoutSelectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    @Binding var selection: WorkoutLog.ID?
    /// 캘린더에서 고른 날. 고른 날의 일정을 이 칸에 보여 주지 않으면 `nil`이다.
    let day: Date?
    @State private var isDeleteFailed = false

    var body: some View {
        Group {
            if let day {
                NavigationStack {
                    WorkoutDayList(day: day, logs: logs, records: records, selection: $selection, onDelete: delete)
                        .navigationDestination(item: $selection) { id in
                            if let log = logs.first(where: { $0.id == id }) {
                                WorkoutDetailView(log: log) { delete([log]) }
                            }
                        }
                }
            // 다른 기기에서 삭제된 기록을 참조하지 않도록 목록에서 다시 찾는다.
            } else if let log = logs.first(where: { $0.id == selection }) {
                NavigationStack {
                    WorkoutDetailView(log: log) { delete([log]) }
                }
                .id(log.id)
            } else {
                ContentUnavailableView("일정을 선택하세요", systemImage: "list.bullet")
            }
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private func delete(_ targets: [WorkoutLog]) {
        selection = nil
        withAnimation {
            do {
                try modelContext.deleteAndSave(targets)
            } catch {
                isDeleteFailed = true
            }
        }
    }
}
