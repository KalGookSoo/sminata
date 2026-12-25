//

import SwiftUI
import SwiftData

/// 목록을 다시 만들어도 보던 곳에서 이어 보도록 `ContentView`가 갖고 있는 스크롤 위치. 스크롤할 때마다 화면을 다시 그리지 않게 관찰하지 않는다.
final class ListOffset {
    /// 아직 움직이지 않았으면 `nil`이고, 그때는 먼 앞날이 아니라 오늘부터 보여 준다.
    var y: CGFloat?
    /// 새로 만든 목록이 맨 위에서 시작하며 알리는 값이 보던 위치를 덮지 않게, 위치를 되돌린 뒤부터 기록한다.
    var isTracking = false
}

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
    let listOffset: ListOffset

    @State private var export: WorkoutExport?
#if os(macOS)
    @State private var sharingItems: [Any]?
#endif
    @State private var scroll = ScrollPosition()
    @State private var focusedRow: WorkoutLog.ID?
    @State private var isBrowsingPrograms = false
    @State private var isConfirmingDelete = false
    @State private var isDeleteConfirmed = false
    @State private var isDeleteFailed = false
    /// 날짜를 고르고 있는 이동이나 복제.
    @State private var choosingTransfer: WorkoutTransfer?
    @State private var confirmedTransfer: (transfer: WorkoutTransfer, date: Date)?
    /// 방금 이동하거나 복제한 결과. 다른 일정을 고르거나 상세를 열면 지운다.
    @State private var transferResult: WorkoutTransferResult?
    @State private var isTransferFailed = false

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
            ToolbarItem {
                let isDisabled = showsCalendar ? day == today : logs.isEmpty
                Button(action: showToday) {
                    // 도구 막대는 Label의 글자를 숨기므로 직접 배치한다.
                    HStack(spacing: Spacing.small) {
                        Image(systemName: "\(Calendar.current.component(.day, from: today)).calendar")
                            .accessibilityHidden(true)
                        Text("오늘")
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(.tint)
                    .opacity(isDisabled ? 0.4 : 1)
                }
                .help("오늘로 이동")
                .disabled(isDisabled)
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
        // 삭제처럼 화면이 닫힌 뒤에 옮겨, 화면의 개수가 먼저 바뀌거나 실패 알림이 가려지지 않게 한다.
        .sheet(item: $choosingTransfer) {
            guard let (transfer, date) = confirmedTransfer else { return }
            confirmedTransfer = nil
            perform(transfer, to: date)
        } content: { transfer in
            WorkoutTransferView(
                transfer: transfer, logs: checkedLogs, allLogs: logs, records: records, checkedCounts: checkedCounts,
                date: today
            ) { confirmedTransfer = (transfer, $0) }
        }
        .alert("저장하지 못했습니다", isPresented: $isTransferFailed) {}
        .onChange(of: checking.ids) {
            if !checking.ids.isEmpty { transferResult = nil }
        }
        .onChange(of: selection) { transferResult = nil }
    }

    /// 목록에서는 오늘 일정으로 옮기고, 캘린더에서는 오늘을 고른다.
    private func showToday() {
        withAnimation(reduceMotion ? nil : .default) {
            if showsCalendar {
                day = today
            } else {
                scrollsToToday = true
            }
        }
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
                CheckingBar(logs: checkedLogs, exportButton: exportButton(checkedLogs)) { transfer, date in
                    if let date {
                        perform(transfer, to: date)
                    } else {
                        choosingTransfer = transfer
                    }
                } onClear: {
                    checking.clear()
                } onDelete: {
                    isConfirmingDelete = true
                }
                .checkingBarStyle()
                .transition(barTransition)
            } else if let transferResult {
                WorkoutTransferNotice(result: transferResult) {
                    undo(transferResult)
                } onClose: {
                    self.transferResult = nil
                }
                .checkingBarStyle()
                .transition(barTransition)
            }
        }
        .animation(.snappy(duration: 0.25), value: checkedLogs.isEmpty)
        .animation(.snappy(duration: 0.25), value: transferResult == nil)
    }

    private var barTransition: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity)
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

    /// 막대가 나타나거나 사라져도 목록과 캘린더가 움직이지 않게 위에 띄운다.
    private var content: some View {
        mainView.overlay(alignment: .bottom) {
            checkingBar
#if os(macOS)
                .background(SharingPicker(items: $sharingItems))
#endif
        }
    }

#if os(macOS)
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
                .checkingBarMargin()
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
        let days = WorkoutLog.groupedByDay(logs)
        let order = days.flatMap(\.logs).map(\.id)
        let isChecking = !checkedLogs.isEmpty
        ScrollViewReader { proxy in
            let scrollToToday = {
                guard let day = WorkoutLog.dayToShow(in: days.map(\.date), today: today) else { return }
                proxy.scrollTo(day, anchor: .top)
            }
            List {
                ForEach(days, id: \.date) { day in
                    let header = CheckableSectionHeader(
                        day: day.date, logs: day.logs, isChecking: isChecking, checking: $checking
                    )
#if os(macOS)
                    Section {
                        rows(day.logs, order: order)
                    } header: {
                        header
                    }
#else
                    // 목록은 묶음의 제목으로 이동하지 못하고 첫 줄로 이동해 제목을 가리므로, 제목을 따로 한 줄로 둔다.
                    Section {
                        header
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                            .listRowBackground(Color.clear)
                            .id(day.date)
                    }
                    .listSectionSpacing(0)
                    Section {
                        rows(day.logs, order: order)
                    }
#endif
                }
            }
            .readableWidth()
            .checkingBarMargin()
            .rowKeyboard(
                isEnabled: selection == nil, order: order, focusedRow: $focusedRow, checking: $checking
            ) {
                selection = $0
            }
            .scrollPosition($scroll)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, y in
                if listOffset.isTracking { listOffset.y = y }
            }
            .onAppear {
                if let y = listOffset.y {
                    scroll.scrollTo(y: y)
                } else {
                    scrollToToday()
                }
                Task { listOffset.isTracking = true }
            }
            .onDisappear { listOffset.isTracking = false }
            .onChange(of: scrollsToToday, initial: true) {
                guard scrollsToToday else { return }
                scrollsToToday = false
                scrollToToday()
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

    private func perform(_ transfer: WorkoutTransfer, to date: Date) {
        withAnimation(reduceMotion ? nil : .default) {
            do {
                let result = try modelContext.perform(transfer, checkedLogs, to: date)
                checking.clear()
                transferResult = result
                let announcement = [result.message(today: today), result.note].compactMap(\.self).joined(separator: "\n")
                AccessibilityNotification.Announcement(announcement).post()
            } catch {
                isTransferFailed = true
            }
        }
    }

    private func undo(_ result: WorkoutTransferResult) {
        withAnimation(reduceMotion ? nil : .default) {
            do {
                try modelContext.undo(result)
                transferResult = nil
            } catch {
                isTransferFailed = true
            }
        }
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
