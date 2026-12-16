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
    let isCompact: Bool

    @State private var isAdding = false
    @State private var isExporting = false
    @State private var isDeleteFailed = false

    var body: some View {
        Group {
            if !showsCalendar {
                list
            } else if isCompact {
                VStack(spacing: 0) {
                    calendar
                    dayList
                }
            } else {
                wideCalendar
            }
        }
        .safeAreaBar(edge: .top) {
            Picker("보기", selection: $showsCalendar) {
                Text("목록").tag(false)
                Text("캘린더").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: isCompact ? .infinity : 320)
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
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private var calendar: some View {
        WorkoutCalendarView(logs: logs, records: records, day: $day, isCompact: isCompact)
    }

    private var dayList: some View {
        WorkoutDayList(day: day, logs: logs, records: records, selection: $selection, onDelete: delete)
    }

    /// 너비가 넉넉하면 고른 날의 일정을 캘린더 오른쪽에, 아니면 아래에 둔다.
    private var wideCalendar: some View {
        GeometryReader { geometry in
            if geometry.size.width >= 950 {
                HStack(spacing: 0) {
                    calendar
                    Divider()
                    dayList.frame(width: 320)
                }
            } else {
                VStack(spacing: 0) {
                    calendar
                    Divider()
                    dayList.frame(height: geometry.size.height / 3)
                }
            }
        }
        .navigationDestination(item: $selection) { id in
            if let log = logs.first(where: { $0.id == id }) {
                WorkoutDetailView(log: log) { delete([log]) }
            }
        }
    }

    @ViewBuilder
    private var list: some View {
        let todayPlans = logs.filter { $0.date == today && $0.progress(on: today) == .planned }
        let others = logs.filter { !todayPlans.contains($0) }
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

/// 목록에서 선택한 기록의 상세. 선택한 기록이 없으면 안내를 보여 준다.
struct WorkoutSelectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var logs: [WorkoutLog]

    @Binding var selection: WorkoutLog.ID?
    @State private var isDeleteFailed = false

    var body: some View {
        Group {
            // 다른 기기에서 삭제된 기록을 참조하지 않도록 목록에서 다시 찾는다.
            if let log = logs.first(where: { $0.id == selection }) {
                NavigationStack {
                    WorkoutDetailView(log: log) { delete(log) }
                }
                .id(log.id)
            } else {
                ContentUnavailableView("일정을 선택하세요", systemImage: "list.bullet")
            }
        }
        .alert("삭제하지 못했습니다", isPresented: $isDeleteFailed) {}
    }

    private func delete(_ log: WorkoutLog) {
        selection = nil
        withAnimation {
            do {
                try modelContext.deleteAndSave([log])
            } catch {
                isDeleteFailed = true
            }
        }
    }
}
