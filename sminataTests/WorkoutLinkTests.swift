//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct WorkoutLinkTests {
    private let day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!
    private let stored = "겟업 자세 가이드 https://youtu.be/abc\nhttps://example.com/x"

    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    @Test func 저장한_글을_제목과_주소로_나눠_읽고_그대로_다시_쓴다() {
        let links = WorkoutLink.links(in: stored)
        #expect(links == [
            WorkoutLink(title: "겟업 자세 가이드", address: "https://youtu.be/abc"),
            WorkoutLink(address: "https://example.com/x"),
        ])
        #expect(WorkoutLink.text(of: links) == stored)
        #expect(WorkoutLink.links(in: " \n\r\n").isEmpty)
    }

    @Test func 저장할_때_공백과_줄바꿈을_정리하고_빈_링크는_버린다() {
        let links = [
            WorkoutLink(title: " 첫 줄\n둘째 줄 ", address: " youtu.be/abc \n"),
            WorkoutLink(title: " ", address: "\n"),
        ]
        #expect(WorkoutLink.canSave(links))
        #expect(WorkoutLink.text(of: links) == "첫 줄 둘째 줄 https://youtu.be/abc")
    }

    @Test(arguments: [
        ("youtu.be/abc", "https://youtu.be/abc"), ("http://example.com", "http://example.com"),
        ("example.com:8080/x", "https://example.com:8080/x"),
        ("example.com/?u=https://a.com", "https://example.com/?u=https://a.com"),
    ])
    func 스킴이_없으면_https를_붙인다(address: String, expected: String) {
        #expect(WorkoutLink(address: address).url?.absoluteString == expected)
    }

    @Test(arguments: [
        "", "가이드", "https://", "https://가이드", "youtu.be/a b", "ftp://example.com", "youtube://abc",
        "mailto:me@example.com", "tel:010-1234-5678", "javascript:alert(1)",
    ])
    func 웹_주소가_아니면_저장할_수_없다(address: String) {
        let link = WorkoutLink(title: "제목", address: address)
        #expect(link.url == nil)
        #expect(!WorkoutLink.canSave([link]))
        var draft = WorkoutDraft()
        draft.exercise = "백스쿼트"
        #expect(draft.canSave)
        draft.resultLinks = [link]
        #expect(!draft.canSave)
    }

    @Test func 카드는_붙인_링크를_먼저_보여_주고_같은_주소는_한_번만_쓴다() {
        let cards = WorkoutLink.cards(
            links: "가이드 https://a.com/1", note: "https://b.com/2 다음 https://a.com/1 다시 https://b.com/2"
        )
        #expect(cards.map(\.title) == ["가이드", ""])
        #expect(cards.map(\.url.absoluteString) == ["https://a.com/1", "https://b.com/2"])
    }

    @Test func 복사하면_계획_링크만_옮긴다() {
        let log = WorkoutLog(date: day, exercise: "백스쿼트", planLinks: stored, resultLinks: "https://a.com")
        #expect(WorkoutDraft(copying: log).planLinks == WorkoutLink.links(in: stored))
        #expect(WorkoutDraft(copying: log).resultLinks.isEmpty)
        let edited = WorkoutLog(date: day, exercise: "")
        WorkoutDraft(log).apply(to: edited)
        #expect([edited.planLinks, edited.resultLinks] == [stored, "https://a.com"])
    }

    @Test func 결과에_링크만_있어도_완료로_본다() {
        #expect(WorkoutLog(date: day, exercise: "백스쿼트", resultLinks: stored).progress() == .completed)
        #expect(WorkoutLog(date: day, exercise: "백스쿼트", planLinks: stored).progress() == .missed)
    }

    @Test func 공유_텍스트에_링크를_넣는다() {
        let log = WorkoutLog(date: day, exercise: "백스쿼트", plan: "계획", result: "결과", planLinks: stored, resultLinks: "https://a.com")
        #expect(log.exportNotes == "상태: 완료\n계획: 계획\n계획 링크: \(stored)\n결과: 결과\n결과 링크: https://a.com")
    }

    @Test func 링크가_다르면_겹친_기록으로_보지_않는다() throws {
        let context = try makeContext()
        context.insert(WorkoutLog(date: day, exercise: "백스쿼트", sheetID: "1"))
        context.insert(WorkoutLog(date: day, exercise: "백스쿼트", planLinks: stored, sheetID: "1"))
        context.insert(WorkoutLog(date: day, exercise: "백스쿼트", resultLinks: stored, sheetID: "1"))
        try context.save()
        try context.deleteDuplicates()
        #expect(try context.fetchCount(FetchDescriptor<WorkoutLog>()) == 3)
    }

    @Test func 내보낸_CSV를_가져오면_링크가_복원된다() throws {
        let log = WorkoutLog(date: day, exercise: "백스쿼트", planLinks: stored, resultLinks: "\"쉼표, 따옴표\" https://a.com")
        let context = try makeContext()
        let csv = try CSVImport(text: CSVFile(logs: [log]).text, context: context)
        #expect(csv.errors.isEmpty)
        try csv.save(in: context)
        let restored = try #require(try context.fetch(FetchDescriptor<WorkoutLog>()).first)
        #expect([restored.planLinks, restored.resultLinks] == [log.planLinks, log.resultLinks])
    }

    @Test func CSV의_링크_칸은_없어도_되고_잘못된_주소는_알린다() throws {
        let header = "운동일시,운동종목,부하,반복수,라운드수,성공여부,프로그램설명,결과,계획"
        let context = try makeContext()
        for old in ["\(header)\n2026. 1. 5,백스쿼트,,,,,,,", "식별자,\(header)\n1,2026. 1. 5,백스쿼트,,,,,,,"] {
            let csv = try CSVImport(text: old, context: context)
            #expect(csv.addedCount == 1 && csv.errors.isEmpty)
        }
        let csv = try CSVImport(text: "\(header),계획링크\n2026. 1. 5,백스쿼트,,,,,,,,가이드 없음", context: context)
        #expect(csv.addedCount == 0)
        #expect(csv.errors.map(\.reason) == ["링크 주소 ‘없음’을(를) 읽을 수 없습니다."])
        #expect(throws: CSVImport.FileError.unknownHeader) {
            try CSVImport(text: "\(header),계획링크,계획링크\n", context: context)
        }
    }

    @Test func 계획_파일에는_계획_링크만_넣는다() throws {
        let data = try PlanFile(logs: [
            WorkoutLog(date: day, exercise: "백스쿼트", planLinks: stored, resultLinks: "비밀 https://secret.com"),
        ]).encoded()
        #expect(!String(decoding: data, as: UTF8.self).contains("secret"))
        let context = try makeContext()
        try PlanImport(file: PlanFile(data: data), context: context).save(in: context)
        let log = try #require(try context.fetch(FetchDescriptor<WorkoutLog>()).first)
        #expect([log.planLinks, log.resultLinks] == [stored, ""])
    }

    @Test func 계획_파일의_링크는_없어도_되고_웹_주소만_받는다() throws {
        func read(_ links: String) throws -> PlanFile {
            try PlanFile(data: Data(#"{"version":1,"plans":[{"id":"a","date":"2026-01-05","exercise":"백스쿼트","load":"","reps":"","sets":"","method":"","plan":""\#(links)}]}"#.utf8))
        }
        #expect(try read("").plans[0].links == nil)
        #expect(try read(#","links":"가이드 https://a.com""#).plans[0].links == "가이드 https://a.com")
        #expect(throws: PlanFile.FileError.damaged) { try read(#","links":"가이드 youtube://abc""#) }
    }
}
