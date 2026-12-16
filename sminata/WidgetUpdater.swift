//

import SwiftUI
import SwiftData

extension WidgetSnapshot {
    init(logs: [WorkoutLog], records: [OneRepMax], today: Date = .now) {
        let day = today.storedDay()
        workouts = logs
            .filter { $0.storedDay >= day }
            .sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            .map { log in
                Workout(
                    id: log.id, storedDay: log.storedDay, exercise: log.exercise,
                    load: log.load, reps: log.reps, sets: log.sets, progress: log.progress(on: log.date)
                )
            }
        self.records = OneRepMax.groupedByExercise(records)
            .map { Record(exercise: $0.exercise, load: $0.records[0].load, storedDay: $0.records[0].storedDay) }
            .sorted { $0.storedDay > $1.storedDay }
    }

    /// 앱 화면 없이 일정을 바꾼 뒤에 부른다.
    static func refresh(in context: ModelContext) throws {
        try WidgetSnapshot(
            logs: try context.fetch(FetchDescriptor(sortBy: WorkoutLog.listOrder)),
            records: try context.fetch(FetchDescriptor(sortBy: OneRepMax.listOrder))
        ).save()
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
