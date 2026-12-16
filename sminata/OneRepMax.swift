//

import Foundation
import SwiftData

// CloudKit 동기화를 위해 고유값 제약을 쓰지 않고 모든 속성에 기본값을 둔다.
@Model
final class OneRepMax {
    var id: UUID = UUID()
    var exercise: String = ""
    var load: String = ""
    /// 달성일의 UTC 자정. 정렬과 조회에만 쓰고, 화면에는 `date`를 쓴다.
    private(set) var storedDay: Date = Date.distantPast
    /// 작성 일시.
    private(set) var createdAt: Date = Date.distantPast
    var sheetID: String?

    /// 최신 달성일부터, 같은 날은 나중에 작성한 기록부터.
    static let listOrder = [
        SortDescriptor(\OneRepMax.storedDay, order: .reverse),
        SortDescriptor(\OneRepMax.createdAt, order: .reverse),
    ]

    /// 종목별로 묶어 종목 이름순으로 정렬한다. 묶음 안에서는 받은 순서를 유지한다.
    static func groupedByExercise(_ records: [OneRepMax]) -> [(exercise: String, records: [OneRepMax])] {
        // 키보드 자동완성이 붙인 공백 때문에 같은 종목이 나뉘지 않게 한다.
        Dictionary(grouping: records) { $0.exercise.trimmingCharacters(in: .whitespacesAndNewlines) }
            .sorted { $0.key.localizedStandardCompare($1.key) == .orderedAscending }
            .map { (exercise: $0.key, records: $0.value) }
    }

    /// 같은 종목에서 이 기록보다 달성일이 늦은 기록이 없는지. 같은 날이면 나중에 작성한 기록이 최신이다.
    func isLatest(in context: ModelContext) throws -> Bool {
        let records = try context.fetch(FetchDescriptor(sortBy: Self.listOrder))
        return Self.groupedByExercise(records).contains { $0.records[0].id == id }
    }

    /// 현재 시간대로 나타낸 달성일의 시작 시각.
    var date: Date {
        get { storedDay.localDay() }
        set { storedDay = newValue.storedDay() }
    }

    /// CSV의 식별자. 앱에서 만든 기록은 시트 식별자가 없으므로 `id`를 쓴다.
    var csvID: String { sheetID ?? id.uuidString }

    init(date: Date, exercise: String, load: String, sheetID: String? = nil, createdAt: Date = .now) {
        self.storedDay = date.storedDay()
        self.createdAt = createdAt
        self.exercise = exercise
        self.load = load
        self.sheetID = sheetID
    }
}
