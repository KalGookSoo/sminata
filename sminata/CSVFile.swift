//

import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// 전체 기록을 가져오기와 같은 형식으로 만든 CSV 파일.
nonisolated struct CSVFile: Transferable {
    let name: String
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { Data($0.text.utf8) }
            .suggestedFileName { $0.name }
    }
}

@MainActor extension CSVFile {
    /// 다시 가져왔을 때 같은 날의 순서가 유지되도록 작성한 순서대로 넣는다.
    init(logs: [WorkoutLog]) {
        let rows = logs
            .sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            .map { log in
                let status = switch log.status {
                case .planned: ""
                case .success, .failure: log.status.title
                }
                return [
                    log.csvID, Self.day(log.date), log.exercise, log.load, log.reps, log.sets,
                    status, log.method, log.result, log.plan, log.planLinks, log.resultLinks,
                ]
            }
        self.init(name: "일정.csv", text: CSV.text(from: [CSVImport.Kind.workouts.header] + rows))
    }

    init(records: [OneRepMax]) {
        let rows = records
            .sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            .map { [$0.csvID, $0.exercise, $0.load, Self.day($0.date)] }
        self.init(name: "성장 기록.csv", text: CSV.text(from: [CSVImport.Kind.oneRepMax.header] + rows))
    }

    /// 머리글만 있는 가져오기용 빈 파일.
    init(template kind: CSVImport.Kind) {
        self.init(name: "\(kind.title) 템플릿.csv", text: CSV.text(from: [kind.templateHeader]))
    }

    /// `2026. 1. 5` 형식의 날짜.
    private static func day(_ date: Date) -> String {
        let day = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d. %d. %d", day.year!, day.month!, day.day!)
    }
}
