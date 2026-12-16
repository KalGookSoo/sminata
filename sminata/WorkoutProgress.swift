//

import Foundation

/// 입력한 내용과 운동일로 판단한 일정의 상태. 저장하지 않는다.
nonisolated enum WorkoutProgress: String, CaseIterable, Codable {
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
