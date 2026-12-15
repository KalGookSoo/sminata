//

import Foundation
import SwiftData

extension ModelContext {
    /// 한 운동일의 기록을 작성한 순서로 찾는다.
    func workouts(on date: Date) throws -> [WorkoutLog] {
        let day = date.storedDay()
        return try fetch(FetchDescriptor(predicate: #Predicate { $0.storedDay == day }, sortBy: WorkoutLog.listOrder))
    }

    /// 종목의 달성일이 가장 최근인 1RM. 종목은 앞뒤 공백과 대소문자를 무시하고 비교한다.
    func latestOneRepMax(of exercise: String) throws -> OneRepMax? {
        let exercise = exercise.trimmingCharacters(in: .whitespacesAndNewlines)
        return try fetch(FetchDescriptor(sortBy: OneRepMax.listOrder)).first {
            $0.exercise.trimmingCharacters(in: .whitespacesAndNewlines).localizedCaseInsensitiveCompare(exercise) == .orderedSame
        }
    }
}
