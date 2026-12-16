//

import Foundation
import Testing
@testable import sminata

@MainActor
struct ProgramLibraryTests {
    private let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../docs/library")

    @Test func 저장소에_있는_목록의_모든_프로그램을_읽을_수_있다() throws {
        let library = try ProgramLibrary(data: Data(contentsOf: folder.appending(path: "index.json")))
        #expect(!library.programs.isEmpty)
        for entry in library.programs {
            let file = try PlanFile(data: Data(contentsOf: folder.appending(path: entry.file)))
            #expect(file.program?.name == entry.name)
            #expect(file.program?.description == entry.description)
            #expect(file.program?.difficulty == entry.difficulty)
        }
    }

    @Test func 이름이나_설명으로_찾는다() throws {
        let library = try ProgramLibrary(data: Data(#"""
        {"programs":[
            {"file":"a","name":"Strength A","description":"백스쿼트와 풀업","difficulty":"중급"},
            {"file":"b","name":"Strength B","description":"데드리프트","difficulty":"초급"}
        ]}
        """#.utf8))
        func names(_ query: String) -> [String] { library.programs.filter { $0.matches(query) }.map(\.name) }
        #expect(names("") == ["Strength A", "Strength B"])
        #expect(names(" strength a ") == ["Strength A"])
        #expect(names("데드") == ["Strength B"])
        #expect(names("없음").isEmpty)
    }

    @Test func 목록이_아니면_이유를_알린다() {
        #expect(throws: ProgramLibrary.LibraryError.unavailable) { try ProgramLibrary(data: Data("<html>".utf8)) }
    }
}
