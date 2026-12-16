//

import SwiftUI

/// 날짜마다 일정의 상태와 1RM 달성일을 표시하고 날짜를 고르는 캘린더.
struct WorkoutCalendarView: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let logs: [WorkoutLog]
    let records: [OneRepMax]
    @Binding var day: Date
    /// 좁은 화면에서는 내용만큼만 차지하고 한 주로 접을 수 있다. 넓은 화면에서는 남은 공간을 채운다.
    let isCompact: Bool

    @State private var isCollapsed = false
    @State private var width: CGFloat = 0
    /// 날짜 칸에 종목을 적을 수 있는 최소 너비.
    @ScaledMetric(relativeTo: .caption) private var entryWidth: CGFloat = 80

    var body: some View {
        let logs = Dictionary(grouping: logs, by: \.storedDay)
        let records = Dictionary(grouping: records, by: \.storedDay)
        let showsEntries = !isCompact && width / 7 >= entryWidth

        VStack(spacing: Spacing.small) {
            header
            Grid(horizontalSpacing: 0, verticalSpacing: Spacing.medium) {
                GridRow {
                    ForEach(weekdays, id: \.offset) { weekday in
                        Text(weekday.element)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
                ForEach(weeks, id: \.first) { week in
                    GridRow {
                        ForEach(week, id: \.self) { date in
                            let storedDay = date.storedDay()
                            CalendarDayButton(
                                date: date,
                                logs: logs[storedDay] ?? [],
                                records: records[storedDay] ?? [],
                                showsEntries: showsEntries,
                                isSelected: date == day,
                                isDimmed: !calendar.isDate(date, equalTo: day, toGranularity: .month)
                            ) {
                                day = date
                            }
                        }
                    }
                }
            }
            if isCompact {
                let title = isCollapsed ? "한 달 보기" : "한 주 보기"
                Button(title, systemImage: isCollapsed ? "chevron.compact.down" : "chevron.compact.up") {
                    withAnimation { isCollapsed.toggle() }
                }
                .labelStyle(.iconOnly)
                .help(title)
            }
        }
        .buttonStyle(.borderless)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .frame(maxHeight: isCompact ? nil : .infinity, alignment: .top)
        // 일곱 칸에 날짜가 잘리지 않을 만큼만 키운다. 고른 날의 일정은 아래 목록에서 제한 없이 커진다.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 30).onEnded(swipe))
    }

    private var header: some View {
        HStack(spacing: Spacing.large) {
            Text(day, format: .dateTime.year().month(.wide))
                .font(.headline)
                .monospacedDigit()
                .fixedSize()
            Spacer()
            Button("오늘") { withAnimation { day = today } }
                .disabled(day == today)
            Button(isCollapsed ? "이전 주" : "이전 달", systemImage: "chevron.left") { move(by: -1) }
                .labelStyle(.iconOnly)
                .help(isCollapsed ? "이전 주" : "이전 달")
            Button(isCollapsed ? "다음 주" : "다음 달", systemImage: "chevron.right") { move(by: 1) }
                .labelStyle(.iconOnly)
                .help(isCollapsed ? "다음 주" : "다음 달")
        }
    }

    private var weeks: [[Date]] {
        isCollapsed
            ? [CalendarGrid.week(containing: day, calendar: calendar)]
            : CalendarGrid.month(containing: day, calendar: calendar)
    }

    /// 한 주의 시작 요일부터 늘어놓은 요일 이름. 같은 글자가 있을 수 있어 순서로 구분한다.
    private var weekdays: [(offset: Int, element: String)] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array((symbols[first...] + symbols[..<first]).enumerated())
    }

    private func move(by value: Int) {
        withAnimation {
            day = calendar.date(byAdding: isCollapsed ? .weekOfYear : .month, value: value, to: day) ?? day
        }
    }

    private func swipe(_ value: DragGesture.Value) {
        let distance = value.translation
        if abs(distance.width) > abs(distance.height) {
            move(by: distance.width < 0 ? 1 : -1)
        } else if isCompact {
            withAnimation { isCollapsed = distance.height < 0 }
        }
    }
}

private struct CalendarDayButton: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let date: Date
    let logs: [WorkoutLog]
    let records: [OneRepMax]
    /// 상태 표시 대신 종목을 적고 남은 높이를 채운다.
    let showsEntries: Bool
    let isSelected: Bool
    let isDimmed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                // 한 자리 날짜도 두 자리와 같은 크기의 원에 넣는다.
                Text(verbatim: "00")
                    .hidden()
                    .overlay { Text(calendar.component(.day, from: date), format: .number).fixedSize() }
                    .fixedSize()
                    .font(.callout)
                    .monospacedDigit()
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundStyle(isDimmed ? .secondary : .primary)
                    .padding(Spacing.medium)
                    .background(.tint.opacity(isSelected ? 0.2 : 0), in: Circle())
                    .overlay {
                        if date == today {
                            Circle().strokeBorder(.tint)
                        }
                    }
                if showsEntries {
                    entries
                } else {
                    marks
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity, maxHeight: showsEntries ? .infinity : nil, alignment: .top)
            .overlay(alignment: .top) {
                if showsEntries { Divider() }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// 높이에 들어가는 만큼만 적고 나머지는 개수로 알린다. 한 줄도 들어가지 않으면 상태만 표시한다.
    private var entries: some View {
        let count = records.count + logs.count
        return ViewThatFits(in: .vertical) {
            ForEach(Array((0..<count).reversed()), id: \.self) { index in
                let shown = index + 1
                VStack(alignment: .leading, spacing: Spacing.small) {
                    ForEach(records.prefix(shown)) { record in
                        CalendarEntry(exercise: record.exercise, load: record.load, image: "trophy.fill", color: .primary)
                    }
                    ForEach(logs.prefix(max(0, shown - records.count))) { log in
                        let progress = log.progress(on: today)
                        CalendarEntry(
                            exercise: log.exercise, load: log.load, image: progress.markImage, color: progress.color
                        )
                    }
                    if shown < count {
                        Text("+\(count - shown)개")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            marks
        }
        .padding(.horizontal, Spacing.small)
        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
    }

    /// 같은 상태는 하나로 합친다. 표시가 없는 날도 높이가 같도록 빈 표시를 깔아 둔다.
    private var marks: some View {
        HStack(spacing: 0) {
            Image(systemName: "circle").hidden().frame(width: 0)
            ForEach(states.prefix(records.isEmpty ? 3 : 2), id: \.self) { progress in
                Image(systemName: progress.markImage)
                    .foregroundStyle(progress.color)
            }
            if !records.isEmpty {
                Image(systemName: "trophy.fill")
            }
        }
        .font(.caption2)
        .imageScale(.small)
    }

    private var states: [WorkoutProgress] {
        WorkoutProgress.allCases.filter(progresses.contains)
    }

    private var progresses: [WorkoutProgress] {
        logs.map { $0.progress(on: today) }
    }

    private var accessibilityLabel: String {
        let counts = states.map { state in "\(state.title) \(progresses.count { $0 == state })개" }
        return ([date.formatted(.dateTime.month().day().weekday(.wide))] + counts + (records.isEmpty ? [] : ["1RM 달성"]))
            .joined(separator: ", ")
    }
}

/// 날짜 칸에 적는 한 줄. 부하는 잘리지 않고 들어갈 때만 적는다.
private struct CalendarEntry: View {
    let exercise: String
    let load: String
    let image: String
    let color: Color

    var body: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: image)
                .imageScale(.small)
                .foregroundStyle(color)
            ViewThatFits(in: .horizontal) {
                if !load.isEmpty {
                    HStack(spacing: Spacing.small) {
                        Text(exercise)
                        Text(load).foregroundStyle(.secondary).monospacedDigit()
                    }
                }
                Text(exercise)
            }
            .lineLimit(1)
        }
        .font(.caption)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private extension WorkoutProgress {
    /// 수행한 일정은 채운 모양, 아직 수행하지 않은 일정은 빈 모양이다.
    var markImage: String {
        switch self {
        case .planned: "circle"
        case .missed: "circle.dashed"
        case .completed: "circle.fill"
        case .success: "checkmark.circle.fill"
        case .failure: "xmark.circle.fill"
        case .skipped: "minus.circle"
        }
    }
}
