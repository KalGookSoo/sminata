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

    @Test func 목록이_아니면_이유를_알린다() {
        #expect(throws: ProgramLibrary.LibraryError.unavailable) { try ProgramLibrary(data: Data("<html>".utf8)) }
    }
}
