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
    var planLinks: [WorkoutLink] = []
    var resultLinks: [WorkoutLink] = []
    var status = WorkoutStatus.planned

    var canSave: Bool {
        !exercise.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && WorkoutLink.canSave(planLinks) && WorkoutLink.canSave(resultLinks)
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
        planLinks = WorkoutLink.links(in: log.planLinks)
        resultLinks = WorkoutLink.links(in: log.resultLinks)
        status = log.status
    }

    /// 기존 기록을 복사해 새로 계획할 때 쓴다. 운동일은 오늘, 상태는 예정, 결과는 빈 값으로 둔다.
    init(copying log: WorkoutLog) {
        exercise = log.exercise
        load = log.load
        reps = log.reps
        sets = log.sets
        method = log.method
        plan = log.plan
        planLinks = WorkoutLink.links(in: log.planLinks)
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
        log.planLinks = WorkoutLink.text(of: planLinks)
        log.resultLinks = WorkoutLink.text(of: resultLinks)
        log.status = status
    }
}
