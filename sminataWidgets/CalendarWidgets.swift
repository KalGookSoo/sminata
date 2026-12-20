//

import SwiftUI
import WidgetKit

private extension WidgetSnapshot {
    var daysByDate: [Date: Day] {
        Dictionary(days.map { ($0.storedDay, $0) }) { first, _ in first }
    }
}

// MARK: - 이번 주

struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "week", provider: SnapshotProvider()) { entry in
            WeekWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("이번 주")
        .description("이번 주 일정을 얼마나 마쳤는지 요일별로 보여 줍니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemSmall, .systemMedium, .accessoryCircular]
#else
        [.systemSmall, .systemMedium]
#endif
    }
}

private struct WeekWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.calendar) private var calendar
    let entry: SnapshotEntry

    var body: some View {
        let days = entry.snapshot.daysByDate
        let week = CalendarGrid.week(containing: entry.date, calendar: calendar)
        let progresses = week.flatMap { days[$0.storedDay()]?.progresses(on: entry.date) ?? [] }
        let done = progresses.count(where: \.isDone)
        Group {
            switch family {
#if os(iOS)
            case .accessoryCircular:
                gauge(done, of: progresses.count)
#endif
            case .systemSmall:
                VStack(spacing: Spacing.medium) {
                    Text("이번 주").font(.headline)
                    ring(done, of: progresses.count)
                }
            default:
                VStack(alignment: .leading, spacing: Spacing.medium) {
                    HStack {
                        Text("이번 주").font(.headline)
                        Spacer()
                        Text(progresses.isEmpty ? "일정 없음" : "\(progresses.count)개 중 \(done)개 마침")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    HStack(spacing: 0) {
                        ForEach(week, id: \.self) { date in
                            Link(destination: WidgetLink.day(date.storedDay()).url) {
                                dayColumn(date, days[date.storedDay()])
                            }
                        }
                    }
                }
            }
        }
        .monospacedDigit()
        .widgetURL(WidgetLink.day(entry.date.storedDay()).url)
    }

#if os(iOS)
    private func gauge(_ done: Int, of total: Int) -> some View {
        Gauge(value: Double(done), in: 0...Double(max(total, 1))) {
            Text("주간")
        } currentValueLabel: {
            Text("\(done)/\(total)")
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .accessibilityLabel("이번 주 일정 \(total)개 중 \(done)개 마침")
    }
#endif

    private func ring(_ done: Int, of total: Int) -> some View {
        ZStack {
            Circle().stroke(.fill, lineWidth: Spacing.medium)
            Circle()
                .trim(from: 0, to: total == 0 ? 0 : Double(done) / Double(total))
                .stroke(.primary, style: StrokeStyle(lineWidth: Spacing.medium, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(done)/\(total)").font(.title2.weight(.semibold))
                Text("마침")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(Spacing.small)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("이번 주 일정 \(total)개 중 \(done)개 마침")
    }

    private func dayColumn(_ date: Date, _ day: WidgetSnapshot.Day?) -> some View {
        let progresses = day?.progresses(on: entry.date) ?? []
        let isToday = calendar.isDate(date, inSameDayAs: entry.date)
        return VStack(spacing: Spacing.small) {
            Text(date, format: .dateTime.weekday(.narrow))
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(date, format: .dateTime.day())
                .environment(\.locale, Locale(identifier: "en"))
                .font(.headline.weight(isToday ? .bold : .regular))
                .underline(isToday)
            // 표시가 없는 날도 높이가 같도록 빈 표시를 깔아 둔다.
            ZStack {
                Image(systemName: "circle").hidden()
                if let progress = WorkoutProgress.calendarStates(of: progresses).first {
                    Image(systemName: progress.markImage).foregroundStyle(progress.color)
                }
            }
            .font(.title3)
            Text(progresses.isEmpty ? " " : "\(progresses.count)개")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            ([date.formatted(.dateTime.month().day().weekday(.wide))]
                + WorkoutProgress.calendarStates(of: progresses).map { state in "\(state.title) \(progresses.count { $0 == state })개" })
                .joined(separator: ", ")
        )
    }
}

// MARK: - 이번 달

struct MonthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "month", provider: SnapshotProvider()) { entry in
            MonthWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("이번 달")
        .description("운동한 날과 예정된 날을 한 달 캘린더로 보여 줍니다.")
        .supportedFamilies([.systemSmall, .systemLarge])
    }
}

private struct MonthWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.calendar) private var calendar
    let entry: SnapshotEntry

    private var isLarge: Bool { family == .systemLarge }

    var body: some View {
        let days = entry.snapshot.daysByDate
        let month = CalendarGrid.month(containing: entry.date, calendar: calendar)
        let count = month.joined().count {
            calendar.isDate($0, equalTo: entry.date, toGranularity: .month) && (days[$0.storedDay()]?.doneCount ?? 0) > 0
        }
        VStack(spacing: isLarge ? Spacing.medium : Spacing.small) {
            HStack {
                Text(entry.date, format: .dateTime.month(.wide))
                Spacer()
                Text("\(count)일 운동").foregroundStyle(.secondary)
            }
            .font(isLarge ? .headline : .caption.weight(.semibold))
            .lineLimit(1)
            Grid(horizontalSpacing: 0, verticalSpacing: isLarge ? Spacing.small : Spacing.small / 2) {
                GridRow {
                    ForEach(CalendarGrid.weekdaySymbols(calendar: calendar), id: \.offset) { weekday in
                        Text(weekday.element)
                            .font(isLarge ? .caption : .caption2)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
                ForEach(month, id: \.first) { week in
                    GridRow {
                        ForEach(week, id: \.self) { date in
                            Link(destination: WidgetLink.day(date.storedDay()).url) {
                                cell(date, days[date.storedDay()])
                            }
                        }
                    }
                }
            }
            if isLarge { legend }
        }
        .monospacedDigit()
        .dynamicTypeSize(...DynamicTypeSize.large)
        .widgetURL(WidgetLink.day(entry.date.storedDay()).url)
    }

    /// 운동한 날은 채운 원, 아직 수행하지 않은 날은 점선 원으로 나타낸다.
    private func cell(_ date: Date, _ day: WidgetSnapshot.Day?) -> some View {
        let isInMonth = calendar.isDate(date, equalTo: entry.date, toGranularity: .month)
        let isToday = calendar.isDate(date, inSameDayAs: entry.date)
        let isDone = (day?.doneCount ?? 0) > 0
        let isPending = !isDone && day?.progresses.isEmpty == false
        return Text(verbatim: "\(calendar.component(.day, from: date))")
            .font(isLarge ? .subheadline : .caption2)
            .fontWeight(isToday ? .bold : .regular)
            .foregroundStyle(isDone ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if isDone {
                    Circle().fill(.primary)
                } else if isPending {
                    Circle().strokeBorder(.secondary, style: .pending)
                }
            }
            .background {
                if isToday {
                    RoundedRectangle(cornerRadius: Spacing.small).fill(.fill)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isLarge, day?.hasRecord == true {
                    // 채운 원과 겹쳐도 보이도록 배경을 깐다.
                    Image(systemName: "trophy.fill")
                        .font(.caption2)
                        .padding(Spacing.small / 2)
                        .background(.background, in: Circle())
                }
            }
            .opacity(isInMonth ? 1 : 0.3)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                [date.formatted(.dateTime.month().day()), isDone ? "운동함" : isPending ? "수행 전" : "일정 없음", day?.hasRecord == true ? "1RM 달성" : ""]
                    .filter { !$0.isEmpty }
                    .joined(separator: ", ")
            )
    }

    private var legend: some View {
        HStack(spacing: Spacing.large) {
            Label("운동함", systemImage: "circle.fill")
            Label("수행 전", systemImage: "circle.dashed")
            Label("1RM 달성", systemImage: "trophy.fill")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }
}

// MARK: - 꾸준함

struct ConsistencyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "consistency", provider: SnapshotProvider()) { entry in
            ConsistencyWidgetView(entry: entry)
                .widgetURL(WidgetLink.today.url)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("꾸준함")
        .description("몇 주째 이어서 운동했는지, 언제 운동했는지 보여 줍니다.")
        .supportedFamilies(families)
    }

    private var families: [WidgetFamily] {
#if os(iOS)
        [.systemSmall, .systemMedium, .accessoryCircular, .accessoryInline]
#else
        [.systemSmall, .systemMedium]
#endif
    }
}

private struct ConsistencyWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.calendar) private var calendar
    let entry: SnapshotEntry

    var body: some View {
        let streak = entry.snapshot.weekStreak(on: entry.date, calendar: calendar)
        Group {
            switch family {
#if os(iOS)
            case .accessoryInline:
                Label("\(streak)주 연속 운동", systemImage: "flame")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: "flame.fill").font(.caption)
                        Text("\(streak)주").font(.headline)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(streak)주 연속 운동")
#endif
            case .systemSmall:
                VStack(alignment: .leading, spacing: 0) {
                    Image(systemName: "flame.fill")
                        .font(.title2)
                        .accessibilityHidden(true)
                    Spacer(minLength: 0)
                    Text("\(streak)주").font(.largeTitle.bold())
                    Text("연속 운동").font(.headline)
                    Text(lastDone)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, Spacing.small)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            default:
                VStack(alignment: .leading, spacing: Spacing.medium) {
                    HStack {
                        Label("\(streak)주 연속 운동", systemImage: "flame.fill").font(.headline)
                        Spacer()
                        Text(lastDone)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    heatmap
                }
            }
        }
        .monospacedDigit()
    }

    private var lastDone: String {
        guard let day = entry.snapshot.lastDoneDay(on: entry.date) else { return "아직 운동 기록이 없습니다" }
        return "마지막 운동 \(day.relativeDay(to: entry.date))"
    }

    /// 한 열이 한 주다. 많이 한 날일수록 진하다.
    private var heatmap: some View {
        let days = entry.snapshot.daysByDate
        let weeks = (0..<20).reversed().map { offset in
            CalendarGrid.week(containing: calendar.date(byAdding: .day, value: -7 * offset, to: entry.date)!, calendar: calendar)
        }
        return HStack(spacing: Spacing.small / 2) {
            ForEach(weeks, id: \.first) { week in
                VStack(spacing: Spacing.small / 2) {
                    ForEach(week, id: \.self) { date in
                        let count = days[date.storedDay()]?.doneCount ?? 0
                        RoundedRectangle(cornerRadius: Spacing.small / 2)
                            .fill(.primary.opacity([0.1, 0.4, 0.7, 1][min(count, 3)]))
                            .opacity(date > entry.date ? 0 : 1)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("최근 20주 동안 \(weeks.joined().count { $0 <= entry.date && (days[$0.storedDay()]?.doneCount ?? 0) > 0 })일 운동")
    }
}
