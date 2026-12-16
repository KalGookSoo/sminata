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
}
