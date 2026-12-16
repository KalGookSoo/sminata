//

import Foundation
import SwiftData
import UserNotifications

/// 예정일 아침과, 결과가 없을 때 다음 날 아침에 보내는 알림.
struct WorkoutReminder: Equatable {
    static let isEnabledKey = "isWorkoutReminderEnabled"

    let id: String
    let date: Date
    let title: String
    let body: String

    /// 지금 이후에 보낼 알림을 이른 순서로 만든다.
    static func upcoming(for logs: [WorkoutLog], now: Date = .now, calendar: Calendar = .current) -> [WorkoutReminder] {
        let pending = logs.filter { $0.progress(on: now).isPending }
        let reminders = WorkoutLog.groupedByDay(pending).flatMap { day, logs -> [WorkoutReminder] in
            let body = logs.count == 1 ? logs[0].exercise : "\(logs[0].exercise) 외 \(logs.count - 1)개"
            let key = Int(logs[0].storedDay.timeIntervalSince1970)
            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: day),
                  let morning = calendar.date(bySettingHour: 8, minute: 0, second: 0, of: day),
                  let nextMorning = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: nextDay)
            else { return [] }
            return [
                WorkoutReminder(id: "plan-\(key)", date: morning, title: "오늘 예정된 운동이 있습니다", body: body),
                WorkoutReminder(id: "result-\(key)", date: nextMorning, title: "어제 운동 결과를 적어 주세요", body: body),
            ]
        }
        // 시스템은 앱마다 64개까지만 예약한다.
        return Array(reminders.filter { $0.date > now }.sorted { $0.date < $1.date }.prefix(64))
    }

    /// 예약된 알림을 모두 지우고 새로 예약한다.
    static func schedule(_ reminders: [WorkoutReminder]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for reminder in reminders {
            if Task.isCancelled { return }
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
        }
    }

    /// 앱 화면 없이 일정을 바꾼 뒤에 부른다.
    static func refresh(in context: ModelContext) async throws {
        guard UserDefaults.standard.bool(forKey: isEnabledKey) else { return }
        await schedule(upcoming(for: try context.fetch(FetchDescriptor(sortBy: WorkoutLog.listOrder))))
    }
}
