//

import SwiftUI
import SwiftData

extension WidgetSnapshot {
    init(logs: [WorkoutLog], records: [OneRepMax], today: Date = .now) {
        let day = today.storedDay()
        workouts = logs
            .filter { $0.storedDay >= day }
            .sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            .map(Workout.init)
        self.records = OneRepMax.groupedByExercise(records)
            .map { group in
                let points = Growth(records: group.records).points
                return Record(
                    exercise: group.exercise, load: group.records[0].load, storedDay: group.records[0].storedDay,
                    points: points.map { .init(storedDay: $0.date.storedDay(), value: $0.weight.value) },
                    unit: points.last?.weight.unit.rawValue ?? ""
                )
            }
            .sorted { $0.storedDay > $1.storedDay }

        var counts: [String: Int] = [:]
        performances = logs
            .filter { $0.storedDay <= day }
            .sorted { ($0.storedDay, $0.createdAt) > ($1.storedDay, $1.createdAt) }
            .map(Workout.init)
            .filter { workout in
                guard workout.progress.isDone else { return false }
                counts[workout.exercise, default: 0] += 1
                return counts[workout.exercise]! <= Self.performanceLimit
            }

        let progresses = Dictionary(grouping: logs, by: \.storedDay).mapValues { $0.map { $0.progress(on: $0.date) } }
        let recordDays = Set(records.map(\.storedDay))
        days = recordDays.union(progresses.keys).sorted().map {
            Day(storedDay: $0, progresses: progresses[$0] ?? [], hasRecord: recordDays.contains($0))
        }
    }

    /// 위젯에 보여 줄 종목별 지난 기록의 수.
    private static let performanceLimit = 3

    /// 앱 화면 없이 일정을 바꾼 뒤에 부른다.
    static func refresh(in context: ModelContext) throws {
        try WidgetSnapshot(
            logs: try context.fetch(FetchDescriptor(sortBy: WorkoutLog.listOrder)),
            records: try context.fetch(FetchDescriptor(sortBy: OneRepMax.listOrder))
        ).save()
    }
}

private extension WidgetSnapshot.Workout {
    init(_ log: WorkoutLog) {
        self.init(
            id: log.id, storedDay: log.storedDay, exercise: log.exercise.trimmingCharacters(in: .whitespacesAndNewlines),
            load: Weight.displayed(log.load), reps: log.reps, sets: log.sets,
            result: log.result.showingCardTitles.trimmingCharacters(in: .whitespacesAndNewlines), progress: log.progress(on: log.date)
        )
    }
}

private struct WidgetUpdater: ViewModifier {
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    func body(content: Content) -> some View {
        let snapshot = WidgetSnapshot(logs: logs, records: records)
        content.task(id: snapshot) { try? snapshot.save() }
    }
}

extension View {
    /// 일정이나 1RM이 바뀔 때마다 위젯을 갱신한다.
    func updatesWidgets() -> some View {
        modifier(WidgetUpdater())
    }
}
