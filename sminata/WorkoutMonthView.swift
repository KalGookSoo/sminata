//

#if os(macOS)
import SwiftUI

/// Mac 전용 월간 캘린더. 날짜 칸에 종목과 부하를 적는다.
///
/// 창 크기를 바꾸는 동안 다시 계산하지 않도록, 너비나 높이를 재지 않고 적는 줄 수를 고정한다.
struct WorkoutMonthView: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let logs: [WorkoutLog]
    let records: [OneRepMax]
    /// 운동일마다 고른 일정의 개수.
    let checkedCounts: [Date: Int]
    @Binding var day: Date

    var body: some View {
        let logs = Dictionary(grouping: logs, by: \.storedDay)
        let records = Dictionary(grouping: records, by: \.storedDay)

        VStack(spacing: Spacing.small) {
            header
            HStack(spacing: 0) {
                ForEach(CalendarGrid.weekdaySymbols(calendar: calendar), id: \.offset) { weekday in
                    Text(weekday.element)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            VStack(spacing: 0) {
                ForEach(CalendarGrid.month(containing: day, calendar: calendar), id: \.first) { week in
                    Divider()
                    HStack(spacing: 0) {
                        ForEach(week, id: \.self) { date in
                            let storedDay = date.storedDay()
                            MonthDayCell(
                                date: date,
                                entries: entries(records[storedDay] ?? [], logs[storedDay] ?? []),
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
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
    }

    private var header: some View {
        HStack(spacing: Spacing.large) {
            Text(day, format: .dateTime.year().month(.wide))
                .font(.title2.weight(.semibold))
                .monospacedDigit()
            Spacer()
            Button("오늘") { day = today }
                .disabled(day == today)
            Button("이전 달", systemImage: "chevron.left") { move(by: -1) }
                .labelStyle(.iconOnly)
                .help("이전 달")
            Button("다음 달", systemImage: "chevron.right") { move(by: 1) }
                .labelStyle(.iconOnly)
                .help("다음 달")
        }
        .buttonStyle(.borderless)
    }

    private func move(by value: Int) {
        day = calendar.date(byAdding: .month, value: value, to: day) ?? day
    }

    private func entries(_ records: [OneRepMax], _ logs: [WorkoutLog]) -> [MonthEntry] {
        records.map { record in
            MonthEntry(
                id: record.id, exercise: record.exercise, load: record.load,
                state: "1RM 달성", image: "trophy.fill", color: .primary
            )
        } + logs.map { log in
            let progress = log.progress(on: today)
            return MonthEntry(
                id: log.id, exercise: log.exercise, load: Weight.displayed(log.load),
                state: progress.title, image: progress.markImage, color: progress.color
            )
        }
    }
}

private struct MonthEntry: Identifiable {
    let id: UUID
    let exercise: String
    let load: String
    let state: String
    let image: String
    let color: Color
}

private struct MonthDayCell: View {
    private static let maxLines = 3

    @Environment(\.calendar) private var calendar
    @Environment(\.today) private var today

    let date: Date
    let entries: [MonthEntry]
    let checkedCount: Int
    let isSelected: Bool
    let isDimmed: Bool
    let action: () -> Void

    var body: some View {
        // 다 들어가지 않으면 마지막 줄에 나머지 개수를 적는다.
        let shown = entries.count > Self.maxLines ? Self.maxLines - 1 : entries.count
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(calendar.component(.day, from: date), format: .number)
                    .monospacedDigit()
                    .fontWeight(date == today ? .bold : .regular)
                    .foregroundStyle(date == today ? AnyShapeStyle(.tint) : AnyShapeStyle(isDimmed ? .secondary : .primary))
                ForEach(entries.prefix(shown)) { entry in
                    HStack(spacing: Spacing.small) {
                        Image(systemName: entry.image)
                            .imageScale(.small)
                            .foregroundStyle(entry.color)
                        Text("\(entry.exercise) \(Text(entry.load).foregroundStyle(.secondary))")
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                    .font(.caption)
                }
                if shown < entries.count {
                    Text("+\(entries.count - shown)개")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(Spacing.small)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .overlay(alignment: .topTrailing) {
                if checkedCount > 0 {
                    SelectionCount(count: checkedCount).padding(Spacing.small)
                }
            }
            .background(.tint.opacity(isSelected ? 0.2 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var accessibilityLabel: String {
        var parts = [date.formatted(.dateTime.month().day().weekday(.wide))]
        parts += entries.map { "\($0.exercise) \($0.state)" }
        if checkedCount > 0 { parts.append("\(checkedCount)개 선택") }
        return parts.joined(separator: ", ")
    }
}
#endif
