//

import Foundation
import SwiftData

/// 받은 운동계획을 추가하기 전의 상태. `save(in:)`을 부르기 전에는 아무것도 저장하지 않는다.
struct PlanImport: Identifiable {
    struct Item: Identifiable {
        let plan: PlanFile.Plan
        /// 시작일에 맞춰 옮긴 운동일.
        let date: Date
        /// 시작일이 속한 주를 1로 센 주차.
        let week: Int
        let isSkipped: Bool

        var id: String { plan.id }
    }

    let id = UUID()
    let file: PlanFile
    private let firstDay: Date
    private let existing: Set<[String]>

    /// 첫 운동일이 될 날짜. 기본값은 파일의 첫 운동일이다.
    var startDate: Date

    init(file: PlanFile, context: ModelContext) throws {
        self.file = file
        firstDay = file.plans.compactMap(\.storedDay).min()!
        existing = Set(try context.fetch(FetchDescriptor<WorkoutLog>()).map { Self.key(id: $0.planID, day: $0.storedDay) })
        startDate = firstDay.localDay()
    }

    var program: PlanFile.Program? { file.program }

    /// 같은 계획도 다른 날짜에는 다시 추가할 수 있도록 운동일까지 비교한다.
    private static func key(id: String, day: Date) -> [String] { [id, "\(day)"] }

    /// 운동일 사이의 간격을 유지한 채 시작일에 맞춰 옮긴 계획.
    var items: [Item] {
        // UTC 자정끼리 더하고 빼므로 서머 타임의 영향을 받지 않는다.
        let offset = startDate.storedDay().timeIntervalSince(firstDay)
        return file.plans.map { plan in
            let day = plan.storedDay!
            let movedDay = day.addingTimeInterval(offset)
            return Item(
                plan: plan,
                date: movedDay.localDay(),
                week: Int(day.timeIntervalSince(firstDay) / 86_400) / 7 + 1,
                isSkipped: existing.contains(Self.key(id: plan.id, day: movedDay))
            )
        }
    }

    func save(in context: ModelContext) throws {
        // 같은 날의 계획이 파일의 순서대로 정렬되도록 작성 일시를 조금씩 늦춘다.
        let now = Date.now
        for (index, item) in items.enumerated() where !item.isSkipped {
            context.insert(WorkoutLog(
                date: item.date,
                exercise: item.plan.exercise,
                load: item.plan.load,
                reps: item.plan.reps,
                sets: item.plan.sets,
                method: item.plan.method,
                plan: item.plan.plan,
                planLinks: WorkoutLink.text(of: WorkoutLink.links(in: item.plan.links ?? "")),
                shareID: item.plan.id,
                createdAt: now.addingTimeInterval(Double(index) / 1000)
            ))
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
