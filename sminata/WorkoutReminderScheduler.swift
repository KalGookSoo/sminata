//

import SwiftUI
import SwiftData

private struct WorkoutReminderScheduler: ViewModifier {
    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
    @AppStorage(WorkoutReminder.isEnabledKey) private var isEnabled = false

    func body(content: Content) -> some View {
        let reminders = isEnabled ? WorkoutReminder.upcoming(for: logs) : []
        content.task(id: reminders) { await WorkoutReminder.schedule(reminders) }
    }
}

extension View {
    /// 일정이나 알림 설정이 바뀔 때마다 알림을 다시 예약한다.
    func schedulesWorkoutReminders() -> some View {
        modifier(WorkoutReminderScheduler())
    }
}
