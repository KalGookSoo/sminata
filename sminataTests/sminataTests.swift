//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct sminataTests {

    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    @Test func 일지는_입력한_텍스트를_그대로_저장하고_기본_상태는_예정이다() throws {
        let context = try makeContext()
        context.insert(WorkoutLog(date: .now, exercise: "백스쿼트", load: "60kg~", reps: "5+", sets: "5", method: "E2MOM"))
        try context.save()

        let log = try #require(try ModelContext(context.container).fetch(FetchDescriptor<WorkoutLog>()).first)
        #expect(log.exercise == "백스쿼트")
        #expect(log.load == "60kg~")
        #expect(log.reps == "5+")
        #expect(log.method == "E2MOM")
        #expect(log.status == .planned)
        #expect(log.date == Calendar.current.startOfDay(for: .now))
    }

    @Test func 결과와_상태를_바꿔도_계획은_그대로다() throws {
        let context = try makeContext()
        let log = WorkoutLog(date: .now, exercise: "백스쿼트", plan: "같은 속도 유지")
        context.insert(log)
        log.result = "마지막 세트 4회"
        log.status = .failure
        try context.save()

        let saved = try #require(try ModelContext(context.container).fetch(FetchDescriptor<WorkoutLog>()).first)
        #expect(saved.plan == "같은 속도 유지")
        #expect(saved.result == "마지막 세트 4회")
        #expect(saved.status == .failure)
    }

    @Test func 종목이_있어야_저장할_수_있다() {
        var draft = WorkoutDraft()
        #expect(!draft.canSave)
        draft.exercise = "  "
        #expect(!draft.canSave)
        draft.exercise = "백스쿼트"
        #expect(draft.canSave)
    }

    @Test func 작성한_내용을_기록에_그대로_옮긴다() {
        var draft = WorkoutDraft()
        draft.exercise = "백스쿼트"
        draft.load = "20kg"
        draft.reps = "5, 5, 4"
        draft.sets = "10분"
        draft.method = "E2MOM"
        draft.plan = "같은 속도 유지"
        draft.result = "마지막 세트 4회"
        draft.status = .failure

        let log = WorkoutLog(date: .distantPast, exercise: "")
        draft.apply(to: log)
        #expect(WorkoutDraft(log) == draft)
    }

    @Test func 복사한_기록은_오늘_예정이고_결과가_비며_원본을_바꾸지_않는다() {
        let log = WorkoutLog(
            date: .distantPast, exercise: "백스쿼트", load: "60kg", reps: "5", sets: "5", method: "E2MOM",
            plan: "같은 속도 유지", result: "마지막 세트 4회", status: .failure, sheetID: "1", shareID: "2"
        )
        let original = WorkoutDraft(log)

        var draft = WorkoutDraft(copying: log)
        #expect([draft.exercise, draft.load, draft.reps, draft.sets, draft.method, draft.plan]
            == ["백스쿼트", "60kg", "5", "5", "E2MOM", "같은 속도 유지"])
        #expect(draft.date == Calendar.current.startOfDay(for: .now))
        #expect(draft.status == .planned)
        #expect(draft.result.isEmpty)

        draft.load = "65kg"
        draft.apply(to: WorkoutLog(date: draft.date, exercise: draft.exercise))
        #expect(WorkoutDraft(log) == original)
    }

    @Test func 이전에_쓴_값을_최근_순서로_겹치지_않게_제안한다() {
        let history = ["백스쿼트", "", "프론트스쿼트", "백스쿼트 ", "Bench Press", "데드리프트"]
        #expect(InputSuggestions.matching("", in: history).isEmpty)
        #expect(InputSuggestions.matching("스쿼트", in: history) == ["백스쿼트", "프론트스쿼트"])
        #expect(InputSuggestions.matching("bench", in: history) == ["Bench Press"])
        #expect(InputSuggestions.matching("백스쿼트", in: history).isEmpty)
        #expect(InputSuggestions.matching("데드리프트", in: ["클린데드리프트", "데드리프트"]).isEmpty)
        #expect(InputSuggestions.matching("1", in: (11...19).map(String.init)) == ["11", "12", "13"])
    }

    @Test func 최신_운동일부터_같은_날은_작성한_순서로_정렬한다() throws {
        let context = try makeContext()
        let today = Date.now
        let yesterday = today.addingTimeInterval(-86400)
        context.insert(WorkoutLog(date: yesterday, exercise: "어제", createdAt: today.addingTimeInterval(3)))
        context.insert(WorkoutLog(date: today, exercise: "가", createdAt: today.addingTimeInterval(2)))
        context.insert(WorkoutLog(date: today, exercise: "하", createdAt: today.addingTimeInterval(1)))
        try context.save()

        let logs = try context.fetch(FetchDescriptor<WorkoutLog>(sortBy: WorkoutLog.listOrder))
        #expect(logs.map(\.exercise) == ["하", "가", "어제"])
    }

    @Test func 새_1RM을_추가해도_이전_기록이_남고_종목별_최신_기록이_먼저_온다() throws {
        let context = try makeContext()
        let today = Date.now
        let yesterday = today.addingTimeInterval(-86400)
        context.insert(OneRepMax(date: today, exercise: "백스쿼트", load: "95kg", createdAt: today))
        context.insert(OneRepMax(date: today, exercise: "백스쿼트 ", load: "100kg", createdAt: today.addingTimeInterval(1)))
        context.insert(OneRepMax(date: yesterday, exercise: "백스쿼트", load: "110kg", createdAt: today.addingTimeInterval(2)))
        context.insert(OneRepMax(date: yesterday, exercise: "데드리프트", load: "120kg"))
        try context.save()

        let groups = OneRepMax.groupedByExercise(try context.fetch(FetchDescriptor(sortBy: OneRepMax.listOrder)))
        #expect(groups.map(\.exercise) == ["데드리프트", "백스쿼트"])
        #expect(groups.last?.records.map(\.load) == ["100kg", "95kg", "110kg"])
    }

    @Test func 종목과_부하가_있어야_1RM을_저장할_수_있다() {
        var draft = OneRepMaxDraft()
        draft.exercise = "백스쿼트"
        #expect(!draft.canSave)
        draft.load = " "
        #expect(!draft.canSave)
        draft.load = "100kg"
        #expect(draft.canSave)
    }

    @Test func 작성한_1RM을_기록에_그대로_옮긴다() {
        var draft = OneRepMaxDraft()
        draft.exercise = "백스쿼트"
        draft.load = "100kg"

        let record = OneRepMax(date: .distantPast, exercise: "", load: "")
        draft.apply(to: record)
        #expect(OneRepMaxDraft(record) == draft)
    }

    @Test func 일지와_1RM에_작성_일시를_저장한다() throws {
        let context = try makeContext()
        let before = Date.now
        context.insert(WorkoutLog(date: .now, exercise: "백스쿼트"))
        context.insert(OneRepMax(date: .now, exercise: "백스쿼트", load: "100kg"))
        try context.save()

        let saved = ModelContext(context.container)
        let log = try #require(try saved.fetch(FetchDescriptor<WorkoutLog>()).first)
        let record = try #require(try saved.fetch(FetchDescriptor<OneRepMax>()).first)
        #expect((before...Date.now).contains(log.createdAt))
        #expect((before...Date.now).contains(record.createdAt))
    }

    @Test func 일지와_1RM을_삭제한다() throws {
        let context = try makeContext()
        let log = WorkoutLog(date: .now, exercise: "백스쿼트")
        let record = OneRepMax(date: .now, exercise: "백스쿼트", load: "100kg")
        context.insert(log)
        context.insert(record)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<OneRepMax>()) == 1)

        context.delete(log)
        context.delete(record)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<WorkoutLog>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<OneRepMax>()) == 0)
    }

    @Test func 한_운동일의_기록을_작성한_순서로_찾는다() throws {
        let context = try makeContext()
        let today = Calendar.current.startOfDay(for: .now)
        context.insert(WorkoutLog(date: today, exercise: "둘째", createdAt: today.addingTimeInterval(2)))
        context.insert(WorkoutLog(date: today, exercise: "첫째", createdAt: today.addingTimeInterval(1)))
        context.insert(WorkoutLog(date: today.addingTimeInterval(-1), exercise: "어제"))
        try context.save()

        #expect(try context.workouts(on: today.addingTimeInterval(3600)).map(\.exercise) == ["첫째", "둘째"])
        #expect(try context.workouts(on: today.addingTimeInterval(-10 * 86400)).isEmpty)
    }

    @Test func 종목의_최신_1RM을_찾는다() throws {
        let context = try makeContext()
        context.insert(OneRepMax(date: .now, exercise: "Back Squat ", load: "100kg"))
        context.insert(OneRepMax(date: .now.addingTimeInterval(-86400), exercise: "back squat", load: "110kg"))
        context.insert(OneRepMax(date: .now, exercise: "데드리프트", load: "120kg"))
        try context.save()

        #expect(try context.latestOneRepMax(of: " back squat")?.load == "100kg")
        #expect(try context.latestOneRepMax(of: "스쿼트") == nil)
    }

    @Test(arguments: ["Pacific/Kiritimati", "America/Los_Angeles", "Pacific/Pago_Pago", "UTC"])
    func 시간대를_바꿔도_날짜가_밀리지_않는다(identifier: String) throws {
        var seoul = Calendar(identifier: .gregorian)
        seoul.timeZone = try #require(TimeZone(identifier: "Asia/Seoul"))
        var other = Calendar(identifier: .gregorian)
        other.timeZone = try #require(TimeZone(identifier: identifier))

        for hour in [0, 23] {
            let entered = try #require(seoul.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: hour)))
            let shown = entered.storedDay(in: seoul.timeZone).localDay(in: other.timeZone)
            #expect(other.dateComponents([.year, .month, .day], from: shown) == DateComponents(year: 2026, month: 1, day: 5))
        }
    }

}
