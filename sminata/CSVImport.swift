//

import Foundation
import SwiftData

/// 구글 시트에서 내려받은 CSV를 읽은 결과. `save(in:)`을 부르기 전에는 아무것도 저장하지 않는다.
struct CSVImport: Identifiable {
    enum Kind: CaseIterable {
        case workouts
        case oneRepMax

        var title: String {
            switch self {
            case .workouts: "일정"
            case .oneRepMax: "성장 기록"
            }
        }

        var header: [String] {
            switch self {
            case .workouts: ["식별자", "운동일시", "운동종목", "부하", "반복수", "라운드수", "성공여부", "프로그램설명", "결과", "계획", "계획링크", "결과링크"]
            case .oneRepMax: ["식별자", "운동종목", "부하", "운동일시"]
            }
        }

        /// 직접 적는 파일의 머리글. 식별자는 앱이 만든다.
        var templateHeader: [String] { header.filter { $0 != "식별자" } }

        /// 식별자 칸은 앱에서 내보낸 파일에만 있고, 링크 칸은 예전 버전에서 내보낸 파일에 없다.
        func matches(_ columns: [String]) -> Bool {
            let missing = Set(header).subtracting(columns)
            return Set(columns).count == columns.count
                && missing.isSubset(of: ["식별자", "계획링크", "결과링크"])
                && columns.count == header.count - missing.count
        }
    }

    enum FileError: LocalizedError {
        case notUTF8
        case unclosedQuote
        case unknownHeader

        var errorDescription: String? {
            switch self {
            case .notUTF8:
                "UTF-8로 저장한 CSV 파일이 아닙니다."
            case .unclosedQuote:
                "닫히지 않은 따옴표가 있습니다. 파일을 다시 내려받으세요."
            case .unknownHeader:
                "첫 행의 머리글이 맞지 않습니다.\n\n" + Kind.allCases
                    .map { "\($0.title): \($0.templateHeader.joined(separator: ", "))" }
                    .joined(separator: "\n\n")
            }
        }
    }

    struct RowError: Error {
        /// 머리글을 1로 세는 시트의 행 번호.
        var row = 0
        let reason: String
    }

    let id = UUID()
    let kind: Kind
    private(set) var workouts: [(sheetID: String?, draft: WorkoutDraft)] = []
    private(set) var oneRepMaxes: [(sheetID: String?, draft: OneRepMaxDraft)] = []
    private(set) var skippedCount = 0
    private(set) var errors: [RowError] = []

    var addedCount: Int { workouts.count + oneRepMaxes.count }

    init(data: Data, context: ModelContext) throws {
        guard let text = String(data: data, encoding: .utf8) else { throw FileError.notUTF8 }
        try self.init(text: text, context: context)
    }

    /// 파일이나 클립보드의 텍스트를 읽는다. 스프레드시트에서 복사한 셀처럼 머리글이 탭으로 나뉘어 있으면 탭으로 나눈다.
    init(text: String, context: ModelContext) throws {
        let text = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        let separator: Unicode.Scalar = text.prefix(while: { !$0.isNewline }).contains("\t") ? "\t" : ","
        let rows: [[String]]
        do {
            rows = try CSV.parse(text, separator: separator)
        } catch {
            throw FileError.unclosedQuote
        }

        let header = (rows.first ?? []).map(\.trimmed)
        guard let kind = Kind.allCases.first(where: { $0.matches(header) }) else {
            throw FileError.unknownHeader
        }
        self.kind = kind

        // 일지와 1RM의 식별자는 서로 겹칠 수 있으므로 같은 종류끼리만 비교한다.
        let existingIDs: Set<String> = switch kind {
        case .workouts: Set(try context.fetch(FetchDescriptor<WorkoutLog>()).map(\.csvID))
        case .oneRepMax: Set(try context.fetch(FetchDescriptor<OneRepMax>()).map(\.csvID))
        }
        var fileIDs: Set<String> = []

        for (index, values) in rows.enumerated().dropFirst() {
            if values.allSatisfy(\.trimmed.isEmpty) { continue }
            do {
                guard values.count == header.count else {
                    throw RowError(reason: "칸 수가 머리글과 다릅니다.")
                }
                let cells = Dictionary(uniqueKeysWithValues: zip(header, values))
                // 식별자가 없는 행은 새 항목으로 보고 앱이 식별자를 만든다.
                let sheetID = cells["식별자"].map(\.trimmed).flatMap { $0.isEmpty ? nil : $0 }
                if let sheetID {
                    if existingIDs.contains(sheetID) {
                        skippedCount += 1
                        continue
                    }
                    if fileIDs.contains(sheetID) {
                        throw RowError(reason: "식별자 ‘\(sheetID)’이(가) 파일 안에서 겹칩니다.")
                    }
                }
                switch kind {
                case .workouts: workouts.append((sheetID, try Self.workout(cells)))
                case .oneRepMax: oneRepMaxes.append((sheetID, try Self.oneRepMax(cells)))
                }
                if let sheetID { fileIDs.insert(sheetID) }
            } catch let error as RowError {
                errors.append(RowError(row: index + 1, reason: error.reason))
            }
        }
    }

    func save(in context: ModelContext) throws {
        // 같은 날의 기록이 시트의 행 순서대로 정렬되도록 작성 일시를 조금씩 늦춘다.
        let now = Date.now
        for (index, item) in workouts.enumerated() {
            let log = WorkoutLog(
                date: item.draft.date,
                exercise: item.draft.exercise,
                sheetID: item.sheetID,
                createdAt: now.addingTimeInterval(Double(index) / 1000)
            )
            item.draft.apply(to: log)
            context.insert(log)
        }
        for (index, item) in oneRepMaxes.enumerated() {
            context.insert(OneRepMax(
                date: item.draft.date,
                exercise: item.draft.exercise,
                load: item.draft.load,
                sheetID: item.sheetID,
                createdAt: now.addingTimeInterval(Double(index) / 1000)
            ))
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private static func workout(_ cells: [String: String]) throws -> WorkoutDraft {
        var draft = WorkoutDraft()
        draft.date = try date(cells["운동일시"]!)
        draft.exercise = cells["운동종목"]!
        draft.load = cells["부하"]!
        draft.reps = cells["반복수"]!
        draft.sets = cells["라운드수"]!
        draft.method = cells["프로그램설명"]!
        draft.result = cells["결과"]!
        draft.plan = cells["계획"]!
        draft.planLinks = try links(cells["계획링크"] ?? "")
        draft.resultLinks = try links(cells["결과링크"] ?? "")
        let status = cells["성공여부"]!.trimmed
        switch status {
        // 건너뜀은 예전 버전에서 내보낸 파일에만 있다.
        case "", "건너뜀": draft.status = .planned
        case "성공": draft.status = .success
        case "실패": draft.status = .failure
        default: throw RowError(reason: "성공여부 ‘\(status)’을(를) 읽을 수 없습니다.")
        }
        guard draft.canSave else { throw RowError(reason: "운동종목이 없습니다.") }
        return draft
    }

    private static func links(_ text: String) throws -> [WorkoutLink] {
        let links = WorkoutLink.links(in: text)
        if let link = links.first(where: { $0.url == nil }) {
            throw RowError(reason: "링크 주소 ‘\(link.address)’을(를) 읽을 수 없습니다.")
        }
        return links
    }

    private static func oneRepMax(_ cells: [String: String]) throws -> OneRepMaxDraft {
        var draft = OneRepMaxDraft()
        draft.date = try date(cells["운동일시"]!)
        draft.exercise = cells["운동종목"]!
        draft.load = cells["부하"]!
        guard draft.canSave else { throw RowError(reason: "운동종목이나 부하가 없습니다.") }
        return draft
    }

    /// `2026. 1. 5` 형식의 날짜를 읽는다. 뒤에 시각이 붙어 있으면 무시한다.
    private static func date(_ text: String) throws -> Date {
        let calendar = Calendar(identifier: .gregorian)
        guard let match = text.trimmed.wholeMatch(of: /(\d{4})\.\s*(\d{1,2})\.\s*(\d{1,2})\.?(\s.*)?/),
              let year = Int(match.1), let month = Int(match.2), let day = Int(match.3),
              case let components = DateComponents(calendar: calendar, year: year, month: month, day: day),
              components.isValidDate,
              let date = components.date
        else {
            throw RowError(reason: text.trimmed.isEmpty ? "운동일시가 없습니다." : "운동일시 ‘\(text.trimmed)’을(를) 읽을 수 없습니다.")
        }
        return date
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
