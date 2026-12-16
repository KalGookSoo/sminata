//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct DuplicateTests {
    private let day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!

    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    @Test func 두_기기에서_같은_파일을_가져와_겹친_기록은_하나만_남긴다() throws {
        let context = try makeContext()
        // 동기화 전에 두 기기가 따로 가져온 것처럼 같은 식별자의 기록을 두 벌 넣는다.
        for offset in [0.0, 60] {
            let createdAt = day.addingTimeInterval(offset)
            context.insert(WorkoutLog(date: day, exercise: "백스쿼트", load: "60kg", sheetID: "1", createdAt: createdAt))
            context.insert(WorkoutLog(date: day, exercise: "풀업", shareID: "a", createdAt: createdAt))
            context.insert(OneRepMax(date: day, exercise: "백스쿼트", load: "100kg", sheetID: "1", createdAt: createdAt))
        }
        try context.save()
        let logs = try context.fetch(FetchDescriptor<WorkoutLog>())
        let survivors = Set(Dictionary(grouping: logs, by: \.exercise).values.map { $0.map(\.id.uuidString).min()! })

        try context.deleteDuplicates()
        // 기기마다 다른 기록을 남기면 둘 다 지워질 수 있으므로 항상 같은 것을 남긴다.
        #expect(Set(try context.fetch(FetchDescriptor<WorkoutLog>()).map(\.id.uuidString)) == survivors)
        #expect(survivors.count == 2)
        #expect(try context.fetchCount(FetchDescriptor<OneRepMax>()) == 1)
    }

    @Test func 내용이_다르거나_앱에서_직접_쓴_기록은_지우지_않는다() throws {
        let context = try makeContext()
        context.insert(WorkoutLog(date: day, exercise: "백스쿼트", sheetID: "1"))
        context.insert(WorkoutLog(date: day, exercise: "백스쿼트", result: "가볍다", sheetID: "1"))
        for _ in 0..<2 {
            context.insert(WorkoutLog(date: day, exercise: "데드리프트"))
            context.insert(OneRepMax(date: day, exercise: "데드리프트", load: "100kg"))
        }
        try context.save()
        try context.deleteDuplicates()
        #expect(try context.fetchCount(FetchDescriptor<WorkoutLog>()) == 4)
        #expect(try context.fetchCount(FetchDescriptor<OneRepMax>()) == 2)
    }
}
