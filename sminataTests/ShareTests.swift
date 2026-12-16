//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct ShareTests {

    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    private let day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!

    @Test func 공유_텍스트에서_빈_항목은_뺀다() {
        let date = day.formatted(.dateTime.year().month().day().weekday())
        let nextDate = day.addingTimeInterval(86400).formatted(.dateTime.year().month().day().weekday())
        let full = WorkoutLog(
            date: day, exercise: "백스쿼트", load: "60kg", reps: "5", sets: "5", method: "E2MOM",
            plan: "같은 속도 유지", result: "마지막 세트 4회", status: .failure
        )
        let empty = WorkoutLog(date: day.addingTimeInterval(86400), exercise: "데드리프트")
        #expect(WorkoutLog.shareText(of: [empty, full]) == """
        \(date)
        백스쿼트
        부하: 60kg
        횟수: 5
        세트 수: 5
        운동 방식: E2MOM
        상태: 실패
        계획: 같은 속도 유지
        결과: 마지막 세트 4회

        \(nextDate)
        데드리프트
        상태: 미수행
        """)
        #expect(OneRepMax.shareText(of: [OneRepMax(date: day, exercise: "백스쿼트", load: "100kg")])
            == "\(date)\n백스쿼트\n부하: 100kg")
    }

    @Test func 내보낸_일지를_빈_앱에서_가져오면_그대로_복원된다() throws {
        let source = try makeContext()
        source.insert(WorkoutLog(
            date: day, exercise: " 백스쿼트, \"정지\"", load: "60kg\r\n65kg", reps: "5+", sets: "10분", method: "E2MOM",
            plan: "첫 줄\n둘째 줄", result: "\"끝\"", status: .success, sheetID: "17", createdAt: day
        ))
        source.insert(WorkoutLog(date: day, exercise: "데드리프트", status: .failure, createdAt: day.addingTimeInterval(1)))
        source.insert(WorkoutLog(date: day.addingTimeInterval(86400), exercise: "벤치프레스"))
        source.insert(WorkoutLog(date: day.addingTimeInterval(2 * 86400), exercise: "풀업", status: .skipped))
        try source.save()
        let logs = try source.fetch(FetchDescriptor<WorkoutLog>(sortBy: WorkoutLog.listOrder))
        let data = Data(CSVFile(logs: logs).text.utf8)

        let target = try makeContext()
        let csv = try CSVImport(data: data, context: target)
        #expect(csv.errors.isEmpty)
        try csv.save(in: target)
        let restored = try target.fetch(FetchDescriptor<WorkoutLog>(sortBy: WorkoutLog.listOrder))
        #expect(restored.map { WorkoutDraft($0) } == logs.map { WorkoutDraft($0) })
        #expect(restored.map(\.csvID) == logs.map(\.csvID))

        // 내보낸 앱에서 다시 가져와도 중복되지 않는다.
        #expect(try CSVImport(data: data, context: source).skippedCount == 4)
    }

    @Test func 내보낸_1RM을_빈_앱에서_가져오면_그대로_복원된다() throws {
        let source = try makeContext()
        source.insert(OneRepMax(date: day, exercise: "백스쿼트", load: "100kg, 벨트", sheetID: "17", createdAt: day))
        source.insert(OneRepMax(date: day, exercise: "백스쿼트", load: "105kg", createdAt: day.addingTimeInterval(1)))
        try source.save()
        let records = try source.fetch(FetchDescriptor<OneRepMax>(sortBy: OneRepMax.listOrder))

        let target = try makeContext()
        try CSVImport(data: Data(CSVFile(records: records).text.utf8), context: target).save(in: target)
        let restored = try target.fetch(FetchDescriptor<OneRepMax>(sortBy: OneRepMax.listOrder))
        #expect(restored.map { OneRepMaxDraft($0) } == records.map { OneRepMaxDraft($0) })
        #expect(restored.map(\.csvID) == records.map(\.csvID))
    }
}
