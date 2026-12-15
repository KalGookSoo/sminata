//

import Foundation

extension WorkoutLog {
    /// 캘린더와 미리 알림의 제목.
    var exportTitle: String {
        [
            exercise,
            load,
            reps.isEmpty ? "" : "횟수 \(reps)",
            sets.isEmpty ? "" : "세트 \(sets)",
        ]
        .filter { !$0.isEmpty }
        .joined(separator: " · ")
    }

    /// 캘린더와 미리 알림의 메모. 빈 항목은 뺀다.
    var exportNotes: String {
        [
            method.isEmpty ? "" : "운동 방식: \(method)",
            "상태: \(status.title)",
            plan.isEmpty ? "" : "계획: \(plan)",
            result.isEmpty ? "" : "결과: \(result)",
        ]
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    }
}
