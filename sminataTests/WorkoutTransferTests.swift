//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct WorkoutTransferTests {
    private let context: ModelContext
    private let today = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 25))!

    init() throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        context = ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    private func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: today)!
    }

    private func insert(
        _ exercise: String, _ offset: Int, result: String = "", status: WorkoutStatus = .planned
    ) -> WorkoutLog {
        let log = WorkoutLog(
            date: day(offset), exercise: exercise, load: "60kg", reps: "5", sets: "3", method: "EMOM", plan: "계획",
            result: result, status: status, sheetID: exercise, shareID: exercise, createdAt: day(offset)
        )
        context.insert(log)
        return log
    }

    private func logs() throws -> [WorkoutLog] {
        try context.fetch(FetchDescriptor(sortBy: WorkoutLog.listOrder))
    }

    @Test func 여러_날의_일정을_하루로_옮기고_날짜만_바꾼다() throws {
        let squat = insert("백스쿼트", -3)
        let pullUp = insert("풀업", -1)
        let result = try context.perform(.move, [pullUp, squat], to: today)
        #expect(try logs().map(\.exercise) == ["백스쿼트", "풀업"])
        #expect([squat, pullUp].allSatisfy { $0.date == today && $0.load == "60kg" && $0.plan == "계획" })
        #expect(result.message(today: today) == "2개를 오늘로 옮겼습니다")
        #expect(result.note == nil)
        #expect(!context.hasChanges)
    }

    @Test func 결과를_적었거나_이미_그날인_일정은_옮기지_않고_알린다() throws {
        let missed = insert("백스쿼트", -1)
        let written = insert("풀업", -1, result: "5개")
        let failed = insert("벤치프레스", -1, status: .failure)
        let planned = insert("데드리프트", 0)
        let result = try context.perform(.move, [missed, written, failed, planned], to: today)
        #expect(missed.date == today)
        #expect(written.date == day(-1))
        #expect(failed.date == day(-1))
        #expect(Set(result.originalDays.keys) == [missed.id])
        #expect(result.note == "결과를 적은 2개는 그대로 두었습니다\n1개는 이미 그날에 있습니다")
        #expect(WorkoutTransfer.move.targets(in: [written, failed, planned], to: today).isEmpty)
    }

    @Test func 이동을_취소하면_원래_날짜로_돌아간다() throws {
        let squat = insert("백스쿼트", -3)
        let pullUp = insert("풀업", -1)
        try context.undo(try context.perform(.move, [squat, pullUp], to: day(1)))
        #expect(squat.date == day(-3))
        #expect(pullUp.date == day(-1))
    }

    @Test func 옮긴_뒤에_결과를_적거나_다시_옮긴_일정은_취소해도_그대로_둔다() throws {
        let done = insert("백스쿼트", -3)
        let moved = insert("풀업", -1)
        let result = try context.perform(.move, [done, moved], to: today)
        done.status = .success
        moved.date = day(2)
        try context.undo(result)
        #expect(done.date == today)
        #expect(moved.date == day(2))
    }

    @Test func 복제하면_원본을_두고_계획만_원본_순서대로_복사한다() throws {
        let pullUp = insert("풀업", -1, result: "5개", status: .success)
        let squat = insert("백스쿼트", -3)
        let result = try context.perform(.copy, [pullUp, squat], to: today)
        let copies = try logs().filter { $0.date == today }
        #expect(copies.map(\.exercise) == ["백스쿼트", "풀업"])
        #expect(copies.allSatisfy {
            $0.load == "60kg" && $0.reps == "5" && $0.sets == "3" && $0.method == "EMOM" && $0.plan == "계획"
                && $0.result.isEmpty && $0.status == .planned && $0.sheetID == nil && $0.shareID == nil
        })
        #expect(pullUp.date == day(-1) && pullUp.result == "5개" && pullUp.status == .success)
        #expect(squat.date == day(-3))
        #expect(result.message(today: today) == "2개를 오늘로 복제했습니다")
        #expect(result.note == nil)
    }

    @Test func 복제를_취소하면_만든_일정만_지운다() throws {
        let squat = insert("백스쿼트", 0)
        let result = try context.perform(.copy, [squat], to: today)
        #expect(try logs().count == 2)
        try context.undo(result)
        #expect(try logs().map(\.id) == [squat.id])
    }

    @Test func 복제한_뒤에_결과를_적은_일정은_취소해도_지우지_않는다() throws {
        let squat = insert("백스쿼트", -1)
        let result = try context.perform(.copy, [squat], to: today)
        try #require(try logs().first { $0.date == today }).result = "3세트"
        try context.undo(result)
        #expect(try logs().count == 2)
    }
}
