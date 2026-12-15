//

import Foundation

/// 작성 화면에서 저장하기 전까지 들고 있는 입력값.
struct WorkoutDraft: Equatable {
    var date: Date = Calendar.current.startOfDay(for: .now)
    var exercise = ""
    var load = ""
    var reps = ""
    var sets = ""
    var method = ""
    var plan = ""
    var result = ""
    var status = WorkoutStatus.planned

    var canSave: Bool {
        !exercise.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init() {}

    init(_ log: WorkoutLog) {
        date = log.date
        exercise = log.exercise
        load = log.load
        reps = log.reps
        sets = log.sets
        method = log.method
        plan = log.plan
        result = log.result
        status = log.status
    }

    func apply(to log: WorkoutLog) {
        log.date = date
        log.exercise = exercise
        log.load = load
        log.reps = reps
        log.sets = sets
        log.method = method
        log.plan = plan
        log.result = result
        log.status = status
    }
}
