//

import Foundation

enum WorkoutStatus: String, CaseIterable {
    case planned
    case success
    case failure

    var title: String {
        switch self {
        case .planned: "예정"
        case .success: "성공"
        case .failure: "실패"
        }
    }
}
