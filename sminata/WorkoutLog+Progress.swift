//

import SwiftUI

extension WorkoutLog {
    func progress(on today: Date = .now) -> WorkoutProgress {
        switch status {
        case .success: .success
        case .failure: .failure
        case .skipped: .skipped
        case .planned:
            if !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                .completed
            } else if storedDay < today.storedDay() {
                .missed
            } else {
                .planned
            }
        }
    }
}

extension EnvironmentValues {
    /// 오늘의 시작 시각. 날짜가 바뀌면 `ContentView`가 갱신해 상태를 다시 판단하게 한다.
    @Entry var today: Date = Calendar.current.startOfDay(for: .now)
}
