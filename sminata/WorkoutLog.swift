//

import Foundation
import SwiftData

// CloudKit 동기화를 위해 고유값 제약을 쓰지 않고 모든 속성에 기본값을 둔다.
@Model
final class WorkoutLog {
    var id: UUID = UUID()
    /// 운동일의 UTC 자정. 정렬과 조회에만 쓰고, 화면에는 `date`를 쓴다.
    private(set) var storedDay: Date = Date.distantPast
    var exercise: String = ""
    var load: String = ""
    var reps: String = ""
    var sets: String = ""
    var method: String = ""
    var plan: String = ""
    var result: String = ""
    private(set) var statusRawValue: String = WorkoutStatus.planned.rawValue
    var sheetID: String?
    var shareID: String?

    /// 현재 시간대로 나타낸 운동일의 시작 시각.
    var date: Date {
        get { storedDay.localDay() }
        set { storedDay = newValue.storedDay() }
    }

    var status: WorkoutStatus {
        get { WorkoutStatus(rawValue: statusRawValue) ?? .planned }
        set { statusRawValue = newValue.rawValue }
    }

    init(
        date: Date,
        exercise: String,
        load: String = "",
        reps: String = "",
        sets: String = "",
        method: String = "",
        plan: String = "",
        result: String = "",
        status: WorkoutStatus = .planned,
        sheetID: String? = nil,
        shareID: String? = nil
    ) {
        self.storedDay = date.storedDay()
        self.exercise = exercise
        self.load = load
        self.reps = reps
        self.sets = sets
        self.method = method
        self.plan = plan
        self.result = result
        self.statusRawValue = status.rawValue
        self.sheetID = sheetID
        self.shareID = shareID
    }
}
