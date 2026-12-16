//

import SwiftUI

/// 날짜마다 일정의 상태와 1RM 달성일을 표시하고 날짜를 고르는 캘린더.
struct WorkoutCalendarView: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let logs: [WorkoutLog]
    let records: [OneRepMax]
    @Binding var day: Date
    /// 위로 밀어 한 주만 보이게 접을 수 있는지.
    let isCollapsible: Bool

    @State private var isCollapsed = false

    var body: some View {
        let progresses = Dictionary(grouping: logs, by: \.storedDay)
            .mapValues { $0.map { $0.progress(on: today) } }
        let recordDays = Set(records.map(\.storedDay))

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
                                progresses: progresses[storedDay] ?? [],
                                hasRecord: recordDays.contains(storedDay),
                                isSelected: date == day,
                                isDimmed: !calendar.isDate(date, equalTo: day, toGranularity: .month)
                            ) {
                                day = date
                            }
                        }
                    }
                }
            }
            if isCollapsible {
                let title = isCollapsed ? "한 달 보기" : "한 주 보기"
                Button(title, systemImage: isCollapsed ? "chevron.compact.down" : "chevron.compact.up") {
                    withAnimation { isCollapsed.toggle() }
                }
                .labelStyle(.iconOnly)
                .help(title)
            }
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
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
        } else if isCollapsible {
            withAnimation { isCollapsed = distance.height < 0 }
        }
    }
}

private struct CalendarDayButton: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let date: Date
    let progresses: [WorkoutProgress]
    let hasRecord: Bool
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
                marks
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// 같은 상태는 하나로 합친다. 표시가 없는 날도 높이가 같도록 빈 표시를 깔아 둔다.
    private var marks: some View {
        HStack(spacing: 0) {
            Image(systemName: "circle").hidden().frame(width: 0)
            ForEach(states.prefix(hasRecord ? 2 : 3), id: \.self) { progress in
                Image(systemName: progress.markImage)
                    .foregroundStyle(progress.color)
            }
            if hasRecord {
                Image(systemName: "trophy.fill")
            }
        }
        .font(.caption2)
        .imageScale(.small)
    }

    private var states: [WorkoutProgress] {
        WorkoutProgress.allCases.filter(progresses.contains)
    }

    private var accessibilityLabel: String {
        let counts = states.map { state in "\(state.title) \(progresses.count { $0 == state })개" }
        return ([date.formatted(.dateTime.month().day().weekday(.wide))] + counts + (hasRecord ? ["1RM 달성"] : []))
            .joined(separator: ", ")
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
