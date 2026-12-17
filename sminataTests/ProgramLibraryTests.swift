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

    @Test func 목록에_적은_기간과_운동일과_종목이_프로그램_파일과_같다() throws {
        let library = try ProgramLibrary(data: Data(contentsOf: folder.appending(path: "index.json")))
        for entry in library.programs {
            let file = try PlanFile(data: Data(contentsOf: folder.appending(path: entry.file)))
            let days = Set(file.plans.compactMap(\.storedDay)).sorted()
            let weeks = Int(days.last!.timeIntervalSince(days[0]) / 86400) / 7 + 1
            #expect(entry.weeks == weeks)
            #expect(entry.daysPerWeek == (days.count.isMultiple(of: weeks) ? days.count / weeks : nil))
            var exercises: [String] = []
            for plan in file.plans {
                let exercise = plan.exercise.trimmingCharacters(in: .whitespacesAndNewlines)
                if !exercises.contains(exercise) { exercises.append(exercise) }
            }
            #expect(entry.exercises == exercises)
        }
    }

    @Test func 목록에_적은_항목만_요약한다() throws {
        let library = try ProgramLibrary(data: Data(#"""
        {"programs":[
            {"file":"a","name":"A","description":"","difficulty":"중급"},
            {"file":"b","name":"B","description":"","difficulty":"중급","weeks":4,"daysPerWeek":3,"exercises":["데드리프트","풀업","로잉"]},
            {"file":"c","name":"C","description":"","difficulty":"중급","weeks":1,"exercises":["백스쿼트"]}
        ]}
        """#.utf8))
        #expect(library.programs.map(\.summary) == [[], ["4주", "주 3일", "데드리프트 외 2"], ["1주", "백스쿼트"]])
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
