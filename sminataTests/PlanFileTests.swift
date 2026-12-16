//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct PlanFileTests {

    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        DateComponents(calendar: Calendar(identifier: .gregorian), year: year, month: month, day: day).date!
    }

    private func sampleFile() -> PlanFile {
        PlanFile(logs: [
            WorkoutLog(date: day(2026, 3, 1), exercise: "데드리프트"),
            WorkoutLog(
                date: day(2026, 2, 27), exercise: "백스쿼트", load: "60kg", reps: "5", sets: "5", method: "E2MOM",
                plan: "같은 속도 유지", result: "비밀 결과", status: .failure, sheetID: "비밀 식별자"
            ),
        ])
    }

    @Test func 파일에는_계획만_넣고_결과와_상태는_넣지_않는다() throws {
        let data = try sampleFile().encoded()
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let plans = try #require(json["plans"] as? [[String: Any]])
        #expect(Set(json.keys) == ["version", "plans"])
        #expect(Set(plans[0].keys) == ["id", "date", "exercise", "load", "reps", "sets", "method", "plan"])
        #expect(plans.map { $0["date"] as? String } == ["2026-02-27", "2026-03-01"])
        let text = String(decoding: data, as: UTF8.self)
        #expect(!text.contains("비밀"))
        #expect(!text.contains("failure"))
    }

    @Test func 프로그램_정보는_적은_항목만_넣고_다시_읽는다() throws {
        var file = sampleFile()
        file.program = PlanFile.Program(name: " 기초 ", description: "", difficulty: "초급", author: " ")
        let data = try file.encoded()
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["program"] as? [String: String] == ["name": "기초", "difficulty": "초급"])
        #expect(json["version"] as? Int == 1)
        #expect(try PlanFile(data: data) == file)
        #expect(PlanFile.Program(name: "", description: " ", difficulty: "", author: "\n") == nil)
    }

    @Test func 시작일부터_7일씩_주차를_센다() throws {
        let file = PlanFile(logs: [0, 6, 7, 21].map {
            WorkoutLog(date: day(2026, 1, 5 + $0), exercise: "백스쿼트")
        })
        var planImport = try PlanImport(file: file, context: makeContext())
        planImport.startDate = day(2026, 12, 30)
        #expect(planImport.items.map(\.week) == [1, 1, 2, 4])
    }

    @Test func 시작일을_바꾸면_간격을_유지한_채_옮기고_예정_상태로_추가한다() throws {
        let context = try makeContext()
        let file = try PlanFile(data: sampleFile().encoded())
        var planImport = try PlanImport(file: file, context: context)
        #expect(planImport.startDate == day(2026, 2, 27))
        #expect(planImport.items.map(\.date) == [day(2026, 2, 27), day(2026, 3, 1)])

        planImport.startDate = day(2027, 12, 31)
        #expect(planImport.items.map(\.date) == [day(2027, 12, 31), day(2028, 1, 2)])
        #expect(try context.fetchCount(FetchDescriptor<WorkoutLog>()) == 0)

        try planImport.save(in: context)
        let logs = try context.fetch(FetchDescriptor<WorkoutLog>(sortBy: WorkoutLog.listOrder))
        #expect(logs.map(\.exercise) == ["데드리프트", "백스쿼트"])
        #expect(logs.map(\.date) == [day(2028, 1, 2), day(2027, 12, 31)])
        #expect(logs.allSatisfy { $0.status == .planned && $0.result.isEmpty })
        #expect([logs[1].load, logs[1].reps, logs[1].sets, logs[1].method, logs[1].plan]
            == ["60kg", "5", "5", "E2MOM", "같은 속도 유지"])
    }

    @Test func 같은_날짜에_이미_추가한_계획은_건너뛴다() throws {
        let context = try makeContext()
        let file = sampleFile()
        try PlanImport(file: file, context: context).save(in: context)
        let again = try PlanImport(file: file, context: context)
        #expect(again.items.map(\.isSkipped) == [true, true])
        try again.save(in: context)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutLog>()) == 2)

        // 받은 계획을 다시 보내도 식별자가 유지된다.
        let log = try #require(try context.fetch(FetchDescriptor<WorkoutLog>()).first)
        #expect(PlanFile(logs: [log, log]).plans.map(\.id) == [log.shareID])
    }

    @Test func 같은_계획도_다른_날짜에는_다시_추가하고_모두_보낼_수_있다() throws {
        let context = try makeContext()
        let file = sampleFile()
        try PlanImport(file: file, context: context).save(in: context)

        var again = try PlanImport(file: file, context: context)
        again.startDate = day(2026, 3, 1)
        #expect(again.items.map(\.isSkipped) == [false, false])
        try again.save(in: context)
        // 동기화로 겹친 기록을 지울 때도 다시 추가한 기록은 남는다.
        try context.deleteDuplicates()
        let logs = try context.fetch(FetchDescriptor<WorkoutLog>())
        #expect(logs.count == 4)

        let shared = try PlanFile(data: PlanFile(logs: logs).encoded())
        #expect(shared.plans.map(\.date) == ["2026-02-27", "2026-03-01", "2026-03-01", "2026-03-03"])
        #expect(Set(file.plans.map(\.id)).isSubset(of: shared.plans.map(\.id)))
    }

    @Test func 손상되었거나_지원하지_않는_버전이면_이유를_구분해_알린다() throws {
        func read(_ text: String) throws -> PlanFile { try PlanFile(data: Data(text.utf8)) }
        func plan(id: String = "a", date: String = "2026-01-05", exercise: String = "백스쿼트") -> String {
            #"{"id":"\#(id)","date":"\#(date)","exercise":"\#(exercise)","load":"","reps":"","sets":"","method":"","plan":""}"#
        }
        let valid = try read(#"{"version":1,"plans":[\#(plan())]}"#)
        #expect(valid.plans.count == 1)
        #expect(throws: PlanFile.FileError.unsupportedVersion) { try read(#"{"version":2,"items":[]}"#) }
        for text in [
            "", "{}", #"{"version":1}"#, #"{"version":1,"plans":[]}"#,
            #"{"version":1,"plans":[\#(plan(date: "2026-02-30"))]}"#,
            #"{"version":1,"plans":[\#(plan(exercise: " "))]}"#,
            #"{"version":1,"plans":[\#(plan()),\#(plan())]}"#,
        ] {
            #expect(throws: PlanFile.FileError.damaged) { try read(text) }
        }
    }
}
