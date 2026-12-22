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
            "상태: \(progress().title)",
            plan.isEmpty ? "" : "계획: \(plan)",
            planLinks.isEmpty ? "" : "계획 링크: \(planLinks)",
            result.isEmpty ? "" : "결과: \(result)",
            resultLinks.isEmpty ? "" : "결과 링크: \(resultLinks)",
        ]
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    }

    /// 다른 앱에 공유할 텍스트. 빈 항목은 뺀다.
    var shareText: String {
        [
            date.formatted(.dateTime.year().month().day().weekday()),
            exercise,
            load.isEmpty ? "" : "부하: \(load)",
            reps.isEmpty ? "" : "횟수: \(reps)",
            sets.isEmpty ? "" : "세트 수: \(sets)",
            exportNotes,
        ]
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    }

    /// 여러 기록을 지난 날짜부터 이어 붙인 텍스트.
    static func shareText(of logs: [WorkoutLog]) -> String {
        logs
            .sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            .map(\.shareText)
            .joined(separator: "\n\n")
    }
}

extension OneRepMax {
    var shareText: String {
        "\(date.formatted(.dateTime.year().month().day().weekday()))\n\(exercise)\n부하: \(load)"
    }

    /// 여러 기록을 지난 날짜부터 이어 붙인 텍스트.
    static func shareText(of records: [OneRepMax]) -> String {
        records
            .sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            .map(\.shareText)
            .joined(separator: "\n\n")
    }
}
