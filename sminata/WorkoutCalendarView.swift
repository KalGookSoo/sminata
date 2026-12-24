//

import SwiftUI

/// 날짜마다 일정의 상태와 1RM 달성일을 표시하고 날짜를 고르는 캘린더.
struct WorkoutCalendarView: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let logs: [WorkoutLog]
    let records: [OneRepMax]
    /// 운동일마다 고른 일정의 개수.
    let checkedCounts: [Date: Int]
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
                    ForEach(CalendarGrid.weekdaySymbols(calendar: calendar), id: \.offset) { weekday in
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
                                checkedCount: checkedCounts[storedDay] ?? 0,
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
                Button {
                    withAnimation(animation) { isCollapsed.toggle() }
                } label: {
                    Label(title, systemImage: isCollapsed ? "chevron.compact.down" : "chevron.compact.up").touchTarget()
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
        HStack(spacing: Spacing.small) {
            Text(day, format: .dateTime.year().month(.wide))
                .font(.headline)
                .monospacedDigit()
                .fixedSize()
            Spacer()
            Button {
                withAnimation(animation) { day = today }
            } label: {
                Text("오늘").touchTarget()
            }
            .disabled(day == today)
            moveButton(isCollapsed ? "이전 주" : "이전 달", systemImage: "chevron.left", by: -1)
            moveButton(isCollapsed ? "다음 주" : "다음 달", systemImage: "chevron.right", by: 1)
        }
    }

    private func moveButton(_ title: String, systemImage: String, by value: Int) -> some View {
        Button {
            move(by: value)
        } label: {
            Label(title, systemImage: systemImage).touchTarget()
        }
        .labelStyle(.iconOnly)
        .help(title)
    }

    /// 동작 줄이기를 켜면 달을 넘기거나 접을 때 움직이지 않고 바로 바꾼다.
    private var animation: Animation? {
        reduceMotion ? nil : .default
    }

    private var weeks: [[Date]] {
        isCollapsed
            ? [CalendarGrid.week(containing: day, calendar: calendar)]
            : CalendarGrid.month(containing: day, calendar: calendar)
    }

    private func move(by value: Int) {
        withAnimation(animation) {
            day = calendar.date(byAdding: isCollapsed ? .weekOfYear : .month, value: value, to: day) ?? day
        }
    }

    private func swipe(_ value: DragGesture.Value) {
        let distance = value.translation
        if abs(distance.width) > abs(distance.height) {
            move(by: distance.width < 0 ? 1 : -1)
        } else if isCollapsible {
            withAnimation(animation) { isCollapsed = distance.height < 0 }
        }
    }
}

private struct CalendarDayButton: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let date: Date
    let progresses: [WorkoutProgress]
    let hasRecord: Bool
    let checkedCount: Int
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
                    .foregroundStyle(isSelected ? AnyShapeStyle(.onAccent) : AnyShapeStyle(isDimmed ? .secondary : .primary))
                    .padding(Spacing.medium)
                    .background(.tint.opacity(isSelected ? 1 : 0), in: Circle())
                    .overlay {
                        if date == today {
                            // 고른 날이 오늘이면 채운 원 안쪽에 테두리를 그린다.
                            Circle()
                                .inset(by: isSelected ? Spacing.small / 2 : 0)
                                .strokeBorder(isSelected ? AnyShapeStyle(.onAccent) : AnyShapeStyle(.tint))
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if checkedCount > 0 {
                            SelectionCount(count: checkedCount, isCompact: true)
                                // 날짜를 가리지 않을 만큼만 키운다.
                                .dynamicTypeSize(...DynamicTypeSize.large)
                                // 고른 날의 채운 원과 붙어 보이지 않게 띄운다.
                                .padding(Spacing.small / 2)
                                .background(.background, in: RoundedRectangle(cornerRadius: Radius.small))
                                .offset(x: Spacing.medium, y: -Spacing.small)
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
        WorkoutProgress.calendarStates(of: progresses)
    }

    private var accessibilityLabel: String {
        var parts = [date.formatted(.dateTime.month().day().weekday(.wide))]
        if date == today { parts.append("오늘") }
        parts += states.map { state in "\(state.title) \(progresses.count { $0 == state })개" }
        if hasRecord { parts.append("1RM 달성") }
        if checkedCount > 0 { parts.append("\(checkedCount)개 선택") }
        return parts.joined(separator: ", ")
    }
}
