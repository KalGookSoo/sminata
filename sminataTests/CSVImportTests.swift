//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct CSVImportTests {
    private let workoutHeader = "식별자,운동일시,운동종목,부하,반복수,라운드수,성공여부,프로그램설명,결과,계획"

    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    private func read(_ lines: [String], _ context: ModelContext) throws -> CSVImport {
        try CSVImport(data: Data(lines.joined(separator: "\r\n").utf8), context: context)
    }

    @Test func 칸_안의_쉼표와_따옴표와_줄바꿈을_그대로_읽는다() throws {
        let rows = try CSV.parse("a,\"1,2\",\"그는 \"\"끝\"\"\"\r\n\"첫 줄\n둘째 줄\r\n셋째 줄\",,\n")
        #expect(rows == [["a", "1,2", "그는 \"끝\""], ["첫 줄\n둘째 줄\r\n셋째 줄", "", ""]])
    }

    @Test func 스프레드시트에서_복사한_탭_구분_텍스트를_가져온다() throws {
        let csv = try CSVImport(text: "운동종목\t부하\t운동일시\n백스쿼트\t100kg\t2026. 1. 5\n", context: try makeContext())
        #expect(csv.kind == .oneRepMax)
        #expect(csv.oneRepMaxes.map(\.draft.load) == ["100kg"])
    }

    @Test func 일지를_시트_순서대로_가져온다() throws {
        let context = try makeContext()
        let csv = try read([
            workoutHeader,
            "1,2026. 1. 5,백스쿼트,60kg~,5,10분,성공,E2MOM,\"가볍다, 좋다\",\"첫 줄\n둘째 줄\"",
            "2,2026. 1. 5,데드리프트,,,,실패,,,",
            "3,2026. 12. 31,벤치프레스,,,,건너뜀,,,",
        ], context)
        #expect(csv.kind == .workouts)
        #expect(csv.addedCount == 3)
        #expect(try context.fetchCount(FetchDescriptor<WorkoutLog>()) == 0)

        try csv.save(in: context)
        let logs = try context.fetch(FetchDescriptor<WorkoutLog>(sortBy: WorkoutLog.listOrder))
        #expect(logs.map(\.exercise) == ["벤치프레스", "백스쿼트", "데드리프트"])
        #expect(logs.map(\.status) == [.planned, .success, .failure])
        let log = logs[1]
        #expect(log.date == DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date)
        #expect([log.load, log.reps, log.sets, log.method] == ["60kg~", "5", "10분", "E2MOM"])
        #expect(log.result == "가볍다, 좋다")
        #expect(log.plan == "첫 줄\n둘째 줄")
        #expect(log.sheetID == "1")
    }

    @Test func 같은_파일을_다시_가져오면_건너뛰고_일지와_1RM의_식별자는_따로_비교한다() throws {
        let context = try makeContext()
        let workouts = [workoutHeader, "1,2026. 1. 5,백스쿼트,,,,,,,"]
        let records = ["식별자,운동종목,부하,운동일시", "1,백스쿼트,100kg,2026. 1. 5"]
        try read(workouts, context).save(in: context)

        let first = try read(records, context)
        #expect(first.kind == .oneRepMax)
        #expect(first.addedCount == 1)
        try first.save(in: context)

        for lines in [workouts, records] {
            let again = try read(lines, context)
            #expect(again.addedCount == 0)
            #expect(again.skippedCount == 1)
        }
    }

    @Test func 읽을_수_없는_행은_행_번호와_함께_제외한다() throws {
        let csv = try read([
            workoutHeader,
            "1,2026. 1. 5,백스쿼트,,,,,,,",
            "2,2026. 2. 30,백스쿼트,,,,,,,",
            ",,,,,,,,,",
            "3,2026. 1. 5, ,,,,,,,",
            "4,2026. 1. 5,백스쿼트,,,,보류,,,",
            ",2026. 1. 5,백스쿼트,,,,,,,",
            "1,2026. 1. 6,백스쿼트,,,,,,,",
            "5,2026. 1. 5,백스쿼트",
        ], try makeContext())
        #expect(csv.addedCount == 2)
        #expect(csv.errors.map(\.row) == [3, 5, 6, 8, 9])
    }

    @Test func 식별자_칸이_없거나_비어_있으면_새_항목으로_가져온다() throws {
        let context = try makeContext()
        let template = [
            CSVImport.Kind.workouts.templateHeader.joined(separator: ","),
            "2026. 12. 21,스내치,95lb,2,2,,E2MOM,,\"[월요일: 고중량 & 풀 강화] 76%; 훅그립\",,",
            "2026. 12. 21,스내치,95lb,2,2,,E2MOM,,\"[월요일: 고중량 & 풀 강화] 76%; 훅그립\",,",
        ]
        let csv = try read(template, context)
        #expect(csv.kind == .workouts)
        #expect(csv.addedCount == 2)
        #expect(csv.errors.isEmpty)
        try csv.save(in: context)

        let blankIDs = try read([workoutHeader, ",2026. 12. 22,포즈행스내치,80lb,2,10,,EMOM,,"], context)
        #expect(blankIDs.addedCount == 1)
        try blankIDs.save(in: context)

        let logs = try context.fetch(FetchDescriptor<WorkoutLog>())
        #expect(logs.allSatisfy { $0.sheetID == nil })
        #expect(Set(logs.map(\.csvID)).count == 3)
        #expect(logs.first { $0.exercise == "스내치" }?.plan == "[월요일: 고중량 & 풀 강화] 76%; 훅그립")

        let records = try read(["운동종목,부하,운동일시", "스내치,125lb,2026. 12. 25"], context)
        #expect(records.kind == .oneRepMax)
        #expect(records.addedCount == 1)
    }

    @Test func 템플릿은_머리글만_있고_다시_읽을_수_있다() throws {
        for kind in CSVImport.Kind.allCases {
            let file = CSVFile(template: kind)
            #expect(try CSV.parse(file.text) == [kind.templateHeader])
            #expect(!kind.templateHeader.contains("식별자"))
        }
    }

    @Test func 머리글이_맞지_않으면_중단한다() throws {
        let context = try makeContext()
        // 일지에서 열이 빠진 파일을 1RM으로 잘못 읽지 않는다.
        #expect(throws: CSVImport.FileError.unknownHeader) {
            try read(["식별자,운동일시,운동종목,부하,결과", "1,2026. 1. 5,백스쿼트,60kg,"], context)
        }
        #expect(throws: CSVImport.FileError.unknownHeader) { try read([], context) }
        #expect(throws: CSVImport.FileError.unclosedQuote) { try read([workoutHeader, "\"1"], context) }
    }
}
