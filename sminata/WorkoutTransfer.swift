//

import Foundation
import SwiftData

/// 고른 일정을 다른 날로 보내는 방법. 여러 날의 일정도 고른 날 하루로 모은다.
enum WorkoutTransfer: Identifiable {
    case move
    /// 원본은 두고 계획만 복사한다.
    case copy

    var id: Self { self }

    var title: String {
        switch self {
        case .move: "이동"
        case .copy: "복제"
        }
    }

    var systemImage: String {
        switch self {
        case .move: "calendar"
        case .copy: "plus.square.on.square"
        }
    }

    /// 보낼 수 있는 일정. 결과를 적은 일정을 옮기면 실제로 운동한 날이 바뀌므로 이동에서는 뺀다.
    func sendable(_ logs: [WorkoutLog]) -> [WorkoutLog] {
        switch self {
        case .move: logs.filter { !$0.progress().isDone }
        case .copy: logs
        }
    }

    /// `date`로 보내면 바뀌는 일정. 이미 그날에 있는 일정은 옮길 것이 없다.
    func targets(in logs: [WorkoutLog], to date: Date) -> [WorkoutLog] {
        switch self {
        case .move: sendable(logs).filter { $0.storedDay != date.storedDay() }
        case .copy: logs
        }
    }
}

/// 이동하거나 복제한 결과. 실행 취소할 때 쓴다.
struct WorkoutTransferResult {
    let transfer: WorkoutTransfer
    let date: Date
    /// 옮긴 일정의 원래 운동일이나, 복제해 만든 일정의 원본 운동일.
    let originalDays: [WorkoutLog.ID: Date]
    /// 결과를 적어 두어 옮기지 않은 개수.
    let doneCount: Int
    /// 이미 그날에 있어 옮기지 않은 개수.
    let sameDayCount: Int

    func message(today: Date) -> String {
        let day = switch date.storedDay().relativeDay(to: today) {
        case let name where name == "오늘" || name == "내일": name
        default: date.formatted(.dateTime.month().day().weekday())
        }
        return switch transfer {
        case .move: "\(originalDays.count)개를 \(day)로 옮겼습니다"
        case .copy: "\(originalDays.count)개를 \(day)로 복제했습니다"
        }
    }

    /// 옮기지 않은 일정이 있으면 그 이유.
    var note: String? {
        let notes = [
            doneCount > 0 ? "결과를 적은 \(doneCount)개는 그대로 두었습니다" : nil,
            sameDayCount > 0 ? "\(sameDayCount)개는 이미 그날에 있습니다" : nil,
        ].compactMap(\.self)
        return notes.isEmpty ? nil : notes.joined(separator: "\n")
    }
}

extension ModelContext {
    /// 일정을 `date` 하루로 옮기거나 복제하고 바로 저장한다. 저장하지 못하면 되돌리고 오류를 던진다.
    func perform(_ transfer: WorkoutTransfer, _ logs: [WorkoutLog], to date: Date) throws -> WorkoutTransferResult {
        let sendable = transfer.sendable(logs)
        let targets = transfer.targets(in: logs, to: date)
        var originalDays: [WorkoutLog.ID: Date] = [:]
        switch transfer {
        case .move:
            for log in targets {
                originalDays[log.id] = log.storedDay
                log.date = date
            }
        case .copy:
            let now = Date.now
            let sources = targets.sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            for (index, log) in sources.enumerated() {
                var draft = WorkoutDraft(copying: log)
                draft.date = date
                // 같은 날에서는 작성한 순서로 보이므로 원본의 순서대로 작성 일시를 띄운다.
                let copy = WorkoutLog(date: date, exercise: log.exercise, createdAt: now.addingTimeInterval(Double(index) / 1000))
                draft.apply(to: copy)
                insert(copy)
                originalDays[copy.id] = log.storedDay
            }
        }
        try saveOrRollback()
        return WorkoutTransferResult(
            transfer: transfer, date: date, originalDays: originalDays,
            doneCount: logs.count - sendable.count, sameDayCount: sendable.count - targets.count
        )
    }

    /// 이동하거나 복제하기 전으로 되돌린다. 그 뒤에 결과를 적었거나 다른 날로 옮긴 일정은 그대로 둔다.
    func undo(_ result: WorkoutTransferResult) throws {
        let ids = Array(result.originalDays.keys)
        let day = result.date.storedDay()
        let logs = try fetch(FetchDescriptor<WorkoutLog>(predicate: #Predicate { ids.contains($0.id) }))
            .filter { $0.storedDay == day && !$0.progress().isDone }
        switch result.transfer {
        case .move:
            for log in logs {
                if let original = result.originalDays[log.id] { log.date = original.localDay() }
            }
        case .copy:
            logs.forEach(delete)
        }
        try saveOrRollback()
    }

    private func saveOrRollback() throws {
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
