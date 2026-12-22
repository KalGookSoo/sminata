//

import Foundation
import SwiftData

// CloudKit 동기화를 위해 고유값 제약을 쓰지 않고 모든 속성에 기본값을 둔다.
@Model
final class WorkoutLog {
    var id: UUID = UUID()
    /// 운동일의 UTC 자정. 정렬과 조회에만 쓰고, 화면에는 `date`를 쓴다.
    private(set) var storedDay: Date = Date.distantPast
    /// 작성 일시. 같은 운동일의 기록을 작성한 순서로 정렬할 때 쓴다.
    private(set) var createdAt: Date = Date.distantPast
    var exercise: String = ""
    var load: String = ""
    var reps: String = ""
    var sets: String = ""
    var method: String = ""
    var plan: String = ""
    var result: String = ""
    /// 계획과 결과에 붙인 링크. 형식은 `WorkoutLink`를 따른다.
    var planLinks: String = ""
    var resultLinks: String = ""
    private(set) var statusRawValue: String = WorkoutStatus.planned.rawValue
    var sheetID: String?
    var shareID: String?

    /// 최신 운동일부터, 같은 날은 작성한 순서로. 작성 일시가 없던 기록끼리는 종목 이름순이다.
    static let listOrder = [
        SortDescriptor(\WorkoutLog.storedDay, order: .reverse),
        SortDescriptor(\WorkoutLog.createdAt),
        SortDescriptor(\WorkoutLog.exercise),
    ]

    /// 운동일별로 묶어 최신 날짜부터 정렬한다. 묶음 안에서는 받은 순서를 유지한다.
    static func groupedByDay(_ logs: [WorkoutLog]) -> [(date: Date, logs: [WorkoutLog])] {
        Dictionary(grouping: logs, by: \.date)
            .sorted { $0.key > $1.key }
            .map { (date: $0.key, logs: $0.value) }
    }

    /// 현재 시간대로 나타낸 운동일의 시작 시각.
    var date: Date {
        get { storedDay.localDay() }
        set { storedDay = newValue.storedDay() }
    }

    var status: WorkoutStatus {
        get { WorkoutStatus(rawValue: statusRawValue) ?? .planned }
        set { statusRawValue = newValue.rawValue }
    }

    /// CSV의 식별자. 앱에서 만든 기록은 시트 식별자가 없으므로 `id`를 쓴다.
    var csvID: String { sheetID ?? id.uuidString }

    /// 운동계획 파일의 식별자. 받은 계획은 파일에 있던 값을, 앱에서 만든 기록은 `id`를 쓴다.
    var planID: String { shareID ?? id.uuidString }

    init(
        date: Date,
        exercise: String,
        load: String = "",
        reps: String = "",
        sets: String = "",
        method: String = "",
        plan: String = "",
        result: String = "",
        planLinks: String = "",
        resultLinks: String = "",
        status: WorkoutStatus = .planned,
        sheetID: String? = nil,
        shareID: String? = nil,
        createdAt: Date = .now
    ) {
        self.storedDay = date.storedDay()
        self.createdAt = createdAt
        self.exercise = exercise
        self.load = load
        self.reps = reps
        self.sets = sets
        self.method = method
        self.plan = plan
        self.result = result
        self.planLinks = planLinks
        self.resultLinks = resultLinks
        self.statusRawValue = status.rawValue
        self.sheetID = sheetID
        self.shareID = shareID
    }
}
