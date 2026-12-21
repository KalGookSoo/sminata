//

import Foundation
import Testing
#if canImport(UIKit)
import UIKit
#endif
@testable import sminata

@MainActor
struct WorkoutProgressTests {
    private let calendar = Calendar.current
    private let today = Calendar.current.startOfDay(for: .now)

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today)!
    }

    @Test func 결과와_운동일로_상태를_판단한다() {
        #expect(WorkoutLog(date: today, exercise: "스쿼트").progress(on: today) == .planned)
        #expect(WorkoutLog(date: day(1), exercise: "스쿼트", plan: "계획").progress(on: today) == .planned)
        #expect(WorkoutLog(date: day(-1), exercise: "스쿼트", plan: "계획").progress(on: today) == .missed)
        #expect(WorkoutLog(date: day(-1), exercise: "스쿼트", result: " \n").progress(on: today) == .missed)
        #expect(WorkoutLog(date: day(-1), exercise: "스쿼트", result: "5회").progress(on: today) == .completed)
        #expect(WorkoutLog(date: day(-1), exercise: "스쿼트", result: "5회", status: .failure).progress(on: today) == .failure)
        #expect(WorkoutLog(date: today, exercise: "스쿼트", status: .success).progress(on: today) == .success)
    }

    @Test func 미수행_일정을_오늘로_옮기면_예정이_된다() {
        let log = WorkoutLog(date: day(-3), exercise: "스쿼트")
        log.date = today
        #expect(log.progress(on: today) == .planned)
    }

    @Test func 캘린더에_실패와_미수행을_먼저_표시한다() {
        #expect(WorkoutProgress.calendarStates(of: [.success, .completed, .missed, .failure, .success]) == [.failure, .missed, .completed, .success])
        #expect(Set(WorkoutProgress.calendarStates(of: WorkoutProgress.allCases)) == Set(WorkoutProgress.allCases))
    }

#if canImport(UIKit)
    @Test func 캘린더_표시는_배지와_같은_기호의_원이다() {
        for progress in WorkoutProgress.allCases {
            #expect(UIImage(systemName: progress.systemImage) != nil)
            #expect(UIImage(systemName: progress.markImage) != nil, "\(progress.markImage)")
        }
        #expect(WorkoutProgress.planned.markImage == "calendar.circle")
        #expect(WorkoutProgress.success.markImage == "checkmark.circle.fill")
    }
#endif
}
