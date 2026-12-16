//

import Foundation
import Testing
@testable import sminata

@MainActor
struct GrowthTests {
    private let day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!
    private func day(after days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: day)! }

    @Test func 최근_기록의_단위로_맞추고_읽을_수_없는_기록은_이유별로_센다() {
        let growth = Growth(records: [
            OneRepMax(date: day(after: 5), exercise: "백스쿼트", load: "맨몸"),
            OneRepMax(date: day(after: 4), exercise: "백스쿼트", load: "120kg"),
            OneRepMax(date: day(after: 3), exercise: "백스쿼트", load: "110"),
            OneRepMax(date: day(after: 2), exercise: "백스쿼트", load: "225lb"),
            OneRepMax(date: day, exercise: "백스쿼트", load: "0kg"),
        ])
        #expect(growth.points.map(\.date) == [day, day(after: 2), day(after: 4)])
        #expect(growth.points.map(\.weight.text) == ["0kg", "102.1kg", "120kg"])
        #expect(growth.missingUnitCount == 1)
        #expect(growth.unreadableCount == 1)
    }

    @Test func 성공한_일정으로_하루에_가장_높은_1RM_하나를_추정한다() {
        func log(_ days: Int, _ load: String, _ reps: String, _ status: WorkoutStatus = .success) -> WorkoutLog {
            WorkoutLog(date: day(after: days), exercise: "백스쿼트", load: load, reps: reps, status: status)
        }
        let growth = Growth(
            records: [OneRepMax(date: day, exercise: "백스쿼트", load: "120kg")],
            logs: [
                log(3, "100kg", "1"),
                log(1, "90kg", "10"),
                log(1, "100kg", "5회"),
                // 여기부터는 추정에 쓰지 않는다.
                log(1, "150kg", "3", .failure),
                log(2, "150kg", "3", .planned),
                log(4, "60kg", "11"),
                log(5, "100", "5"),
                log(6, "100kg", "5-3-1"),
                log(7, "0kg", "5"),
            ]
        )
        #expect(growth.estimates.map(\.date) == [day(after: 1), day(after: 3)])
        #expect(growth.estimates.map(\.weight.text) == ["120kg", "100kg"])
    }
}
