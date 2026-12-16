//

import Foundation
import Testing
@testable import sminata

@MainActor
struct PlanLinkTests {

    private func file(count: Int) -> PlanFile {
        PlanFile(logs: (0..<count).map { _ in
            WorkoutLog(
                date: .now, exercise: "백스쿼트", load: "60kg", reps: "5", sets: "5", method: "E2MOM",
                plan: "같은 속도 유지?>~", result: "비밀 결과", status: .failure, sheetID: "비밀 식별자"
            )
        })
    }

    @Test func 링크로_만든_계획을_그대로_다시_읽는다() throws {
        for count in 1...20 {
            var file = file(count: count)
            file.program = PlanFile.Program(name: "기초", description: "", difficulty: "초급", author: "")
            let url = try #require(try PlanLink.url(for: file))
            #expect(try PlanLink.file(from: url) == file)
        }
    }

    @Test func 내용은_샵_뒤에만_주소에_쓸_수_있는_글자로_넣는다() throws {
        let url = try #require(try PlanLink.url(for: file(count: 20)))
        let parts = url.absoluteString.split(separator: "#")
        #expect(parts.count == 2)
        #expect(parts[0] == "https://kalgooksoo.github.io/sminata/plan/")
        #expect(parts[1].allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") })
    }

    @Test func 너무_길면_링크를_만들지_않는다() throws {
        #expect(try PlanLink.url(for: file(count: 1000)) == nil)
    }

    @Test func 손상된_링크는_이유를_알린다() throws {
        let text = try #require(try PlanLink.url(for: file(count: 5))).absoluteString
        for damaged in [
            String(text.dropLast(10)), String(text.prefix(60)), text.replacing("#", with: "#AAAA"),
            "https://kalgooksoo.github.io/sminata/plan/", "https://kalgooksoo.github.io/sminata/plan/#",
            "https://kalgooksoo.github.io/sminata/plan/#%ED%95%9C",
        ] {
            #expect(throws: PlanLink.LinkError.damaged) { try PlanLink.file(from: URL(string: damaged)!) }
        }
    }

    @Test func 지원하지_않는_버전의_링크는_업데이트를_안내한다() throws {
        let data = try (Data(#"{"version":2}"#.utf8) as NSData).compressed(using: .zlib) as Data
        let url = URL(string: "https://kalgooksoo.github.io/sminata/plan/#\(data.base64EncodedString())")!
        #expect(throws: PlanFile.FileError.unsupportedVersion) { try PlanLink.file(from: url) }
    }

    @Test func 저장소에_있는_모든_프로그램을_링크로_보낼_수_있다() throws {
        let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../docs/library")
        let library = try ProgramLibrary(data: Data(contentsOf: folder.appending(path: "index.json")))
        for entry in library.programs {
            let file = try PlanFile(data: Data(contentsOf: folder.appending(path: entry.file)))
            #expect(try PlanLink.url(for: file) != nil)
        }
    }
}
