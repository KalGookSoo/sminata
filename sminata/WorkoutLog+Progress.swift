//

import SwiftUI

extension WorkoutLog {
    func progress(on today: Date = .now) -> WorkoutProgress {
        switch status {
        case .success: .success
        case .failure: .failure
        case .planned:
            if !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !resultLinks.isEmpty {
                .completed
            } else if storedDay < today.storedDay() {
                .missed
            } else {
                .planned
            }
        }
    }
}

extension WorkoutLog {
    /// 이 일정보다 앞선 날에 같은 종목을 수행한 기록. 최근에 수행한 것부터 최대 3개다.
    /// - Parameter logs: `listOrder`로 정렬된 일정.
    func previousPerformances(in logs: [WorkoutLog]) -> [WorkoutLog] {
        let name = exercise.trimmingCharacters(in: .whitespacesAndNewlines)
        return Array(logs.lazy.filter {
            $0.storedDay < self.storedDay && $0.progress(on: $0.date).isDone
                && $0.exercise.trimmingCharacters(in: .whitespacesAndNewlines) == name
        }.prefix(3))
    }
}

extension EnvironmentValues {
    /// 오늘의 시작 시각. 날짜가 바뀌면 `ContentView`가 갱신해 상태를 다시 판단하게 한다.
    @Entry var today: Date = Calendar.current.startOfDay(for: .now)
}
