//

import SwiftUI

/// 입력한 내용과 운동일로 판단한 일정의 상태. 저장하지 않는다.
enum WorkoutProgress: CaseIterable {
    case planned
    case missed
    case completed
    case success
    case failure
    case skipped

    var title: String {
        switch self {
        case .planned: "예정"
        case .missed: "미수행"
        case .completed: "완료"
        case .success: "성공"
        case .failure: "실패"
        case .skipped: "건너뜀"
        }
    }

    /// 운동을 수행했는지. 성공 여부는 따지지 않는다.
    var isDone: Bool {
        switch self {
        case .completed, .success, .failure: true
        case .planned, .missed, .skipped: false
        }
    }

    /// 아직 결과를 기다리는지.
    var isPending: Bool { self == .planned || self == .missed }
}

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
