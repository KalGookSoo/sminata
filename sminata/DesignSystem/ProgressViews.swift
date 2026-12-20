//

import SwiftUI

// 앱과 위젯이 함께 쓰는 보기.

/// 직전 기록에서 바뀐 무게.
struct RecordChange: View {
    let record: WidgetSnapshot.Record

    var body: some View {
        if let change = record.change {
            if change == 0 {
                Text("직전과 같음")
            } else {
                // Label은 목록 안에서 아이콘을 강조색으로 칠하므로 직접 배치한다.
                HStack(spacing: Spacing.small) {
                    Image(systemName: change > 0 ? "arrow.up" : "arrow.down")
                    Text("\(Weight.number(abs(change)))\(record.unit)")
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("직전보다 \(Weight.number(abs(change)))\(record.unit) \(change > 0 ? "늘었습니다" : "줄었습니다")")
            }
        }
    }
}

/// 최근 20주 동안 운동한 날. 한 열이 한 주이고, 마친 일정이 많은 날일수록 진하다.
struct ConsistencyHeatmap: View {
    /// 칸을 칠하는 단계. 마지막 단계는 그 수 이상을 모두 포함한다.
    static let levels = 0...3

    static func cell(doneCount: Int) -> some View {
        RoundedRectangle(cornerRadius: Spacing.small / 2)
            .fill(.primary.opacity([0.1, 0.4, 0.7, 1][min(doneCount, levels.upperBound)]))
    }

    @Environment(\.calendar) private var calendar
    let snapshot: WidgetSnapshot
    let date: Date

    var body: some View {
        let days = snapshot.daysByDate
        let weeks = (0..<20).reversed().map { offset in
            CalendarGrid.week(containing: calendar.date(byAdding: .day, value: -7 * offset, to: date)!, calendar: calendar)
        }
        return HStack(spacing: Spacing.small / 2) {
            ForEach(weeks, id: \.first) { week in
                VStack(spacing: Spacing.small / 2) {
                    ForEach(week, id: \.self) { day in
                        let count = days[day.storedDay()]?.doneCount ?? 0
                        Self.cell(doneCount: count)
                            .opacity(day > date ? 0 : 1)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("최근 20주 동안 \(weeks.joined().count { $0 <= date && (days[$0.storedDay()]?.doneCount ?? 0) > 0 })일 운동")
    }
}

/// 히트맵의 칸이 하루에 마친 일정 몇 개를 뜻하는지.
struct ConsistencyHeatmapLegend: View {
    var body: some View {
        HStack(spacing: Spacing.medium) {
            ForEach(ConsistencyHeatmap.levels, id: \.self) { count in
                HStack(spacing: Spacing.small) {
                    ConsistencyHeatmap.cell(doneCount: count)
                        .frame(width: Spacing.large, height: Spacing.large)
                    Text(count == ConsistencyHeatmap.levels.upperBound ? "\(count)개 이상" : "\(count)개")
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("하루에 마친 일정이 많을수록 진하게 칠합니다")
    }
}
