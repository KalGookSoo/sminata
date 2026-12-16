//

import Foundation

/// 사용자가 고른 성공 여부. 화면에 보여 줄 상태는 `WorkoutProgress`로 판단한다.
enum WorkoutStatus: String, CaseIterable {
    case planned
    case success
    case failure
    case skipped

    var title: String {
        switch self {
        case .planned: "선택 안 함"
        case .success: "성공"
        case .failure: "실패"
        case .skipped: "건너뜀"
        }
    }
}
