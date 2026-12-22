//

import CoreTransferable
import Foundation
import UniformTypeIdentifiers

nonisolated extension UTType {
    static let sminataPlan = UTType(exportedAs: "kr.me.seesaw.sminata.plan")
}

/// 다른 사람과 주고받는 운동계획 파일. 결과, 상태, 1RM 기록, 보낸 사람의 정보는 넣지 않는다.
/// 만든 사람은 사용자가 직접 적었을 때만 넣는다.
nonisolated struct PlanFile: Codable, Equatable {
    struct Plan: Codable, Equatable, Identifiable {
        /// 같은 계획을 같은 날짜에 두 번 추가하지 않도록 비교하는 임의의 값.
        let id: String
        /// `2026-01-05` 형식의 운동일.
        let date: String
        let exercise: String
        let load: String
        let reps: String
        let sets: String
        let method: String
        let plan: String
        /// 계획에 붙인 링크. 형식은 `WorkoutLink`를 따르고, 링크가 없으면 `nil`이다.
        var links: String?
    }

    /// 어떤 프로그램인지 알려 주는 선택 항목. 적지 않은 항목은 `nil`이다.
    struct Program: Codable, Equatable {
        let name: String?
        let description: String?
        let difficulty: String?
        let author: String?

        /// 모든 항목이 비어 있으면 `nil`이다.
        init?(name: String, description: String, difficulty: String, author: String) {
            func filled(_ text: String) -> String? {
                let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
                return text.isEmpty ? nil : text
            }
            self.name = filled(name)
            self.description = filled(description)
            self.difficulty = filled(difficulty)
            self.author = filled(author)
            if self.name == nil, self.description == nil, self.difficulty == nil, self.author == nil { return nil }
        }
    }

    enum FileError: LocalizedError {
        case damaged
        case unsupportedVersion

        var errorDescription: String? {
            switch self {
            case .damaged: "파일이 손상되었거나 운동계획 파일이 아닙니다."
            case .unsupportedVersion: "지원하지 않는 버전의 운동계획입니다. 앱을 최신 버전으로 업데이트한 뒤 다시 여세요."
            }
        }
    }

    private struct Version: Decodable {
        let version: Int
    }

    private static let currentVersion = 1
    fileprivate static let dayFormat = Date.ISO8601FormatStyle().year().month().day()

    let version: Int
    /// 이 항목을 모르는 이전 버전의 앱은 무시하고 일정만 읽는다.
    var program: Program?
    let plans: [Plan]

    /// 운동일과 작성한 순서대로 넣는다. 여러 기기에서 같은 파일을 추가해 식별자와 운동일이 겹치는 기록은 하나만 넣는다.
    @MainActor init(logs: [WorkoutLog]) {
        version = Self.currentVersion
        var added: Set<[String]> = []
        var ids: Set<String> = []
        plans = logs
            .sorted { ($0.storedDay, $0.createdAt) < ($1.storedDay, $1.createdAt) }
            .filter { added.insert([$0.planID, "\($0.storedDay)"]).inserted }
            .map { log in
                let date = log.storedDay.formatted(Self.dayFormat)
                // 같은 계획을 여러 날짜에 추가했으면 파일 안에서 식별자가 겹치지 않도록 운동일을 붙인다.
                var id = log.planID
                while !ids.insert(id).inserted { id += "/\(date)" }
                return Plan(
                    id: id,
                    date: date,
                    exercise: log.exercise,
                    load: log.load,
                    reps: log.reps,
                    sets: log.sets,
                    method: log.method,
                    plan: log.plan,
                    links: log.planLinks.isEmpty ? nil : log.planLinks
                )
            }
    }

    init(data: Data) throws {
        let decoder = JSONDecoder()
        guard let version = try? decoder.decode(Version.self, from: data).version else { throw FileError.damaged }
        guard version == Self.currentVersion else { throw FileError.unsupportedVersion }
        guard let file = try? decoder.decode(Self.self, from: data),
              !file.plans.isEmpty,
              Set(file.plans.map(\.id)).count == file.plans.count,
              file.plans.allSatisfy({ plan in
                  !plan.id.isEmpty
                      && !plan.exercise.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                      && plan.storedDay != nil
                      && WorkoutLink.canSave(WorkoutLink.links(in: plan.links ?? ""))
              })
        else { throw FileError.damaged }
        self = file
        program = file.program.flatMap {
            Program(
                name: $0.name ?? "",
                description: $0.description ?? "",
                difficulty: $0.difficulty ?? "",
                author: $0.author ?? ""
            )
        }
    }

    func encoded() throws -> Data {
        try JSONEncoder().encode(self)
    }
}

nonisolated extension PlanFile.Plan {
    /// 운동일의 UTC 자정. 없는 날짜이면 `nil`이다.
    var storedDay: Date? {
        guard let day = try? PlanFile.dayFormat.parse(date), day.formatted(PlanFile.dayFormat) == date else { return nil }
        return day
    }
}

nonisolated extension PlanFile: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .sminataPlan) { try $0.encoded() }
            .suggestedFileName("운동계획.sminata")
    }
}
