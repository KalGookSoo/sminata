//

import Foundation

nonisolated extension URL {
    /// 앱의 웹 페이지가 있는 주소. 도메인을 바꿀 때는 `sminata.entitlements`의 연결된 도메인도 함께 바꾼다.
    static let website = URL(string: "https://kalgooksoo.github.io/sminata/")!
}

/// GitHub Pages에 올린 운동 프로그램 목록. 사용자의 기록이나 정보는 보내지 않는다.
nonisolated struct ProgramLibrary: Decodable {
    struct Entry: Decodable, Identifiable {
        /// 목록 파일과 같은 폴더에 있는 `.sminata` 파일의 이름.
        let file: String
        let name: String
        let description: String
        let difficulty: String

        var id: String { file }

        /// 이름이나 설명에 검색어가 있는지. 검색어가 비어 있으면 모두 맞는다.
        func matches(_ query: String) -> Bool {
            let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
            return query.isEmpty
                || name.localizedStandardContains(query)
                || description.localizedStandardContains(query)
        }
    }

    enum LibraryError: LocalizedError {
        case offline
        case unavailable

        var errorDescription: String? {
            switch self {
            case .offline: "인터넷에 연결되어 있지 않습니다. 이미 추가한 일정은 그대로 쓸 수 있습니다."
            case .unavailable: "프로그램을 읽지 못했습니다. 잠시 뒤에 다시 시도하세요."
            }
        }
    }

    private static let folder = URL.website.appending(path: "library/")

    let programs: [Entry]

    init(data: Data) throws {
        guard let library = try? JSONDecoder().decode(Self.self, from: data) else { throw LibraryError.unavailable }
        self = library
    }

    static func load() async throws -> ProgramLibrary {
        try ProgramLibrary(data: await data(of: "index.json"))
    }

    static func plan(of entry: Entry) async throws -> PlanFile {
        try PlanFile(data: await data(of: entry.file))
    }

    private static func data(of file: String) async throws -> Data {
        // 쿠키와 캐시를 남기지 않는다.
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        do {
            let (data, response) = try await session.data(from: folder.appending(path: file))
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw LibraryError.unavailable }
            return data
        } catch let error as URLError where error.code == .notConnectedToInternet {
            throw LibraryError.offline
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw LibraryError.unavailable
        }
    }
}
