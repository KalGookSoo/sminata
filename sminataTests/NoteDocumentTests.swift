//

import Foundation
import SwiftData
import Testing
@testable import sminata

@MainActor
struct NoteDocumentTests {
    private let day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!
    private let card = NoteCard(title: "가이드", url: URL(string: "https://youtu.be/abc")!)
    private let note = "준비\n[가이드](https://youtu.be/abc)\n마무리 https://a.com/1 참고\nhttps://b.com/2"

    private func makeContext() throws -> ModelContext {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
    }

    @Test(arguments: [
        "", "\n", "글", "글\n\n", "https://a.com", "\nhttps://a.com\n", "https://a.com\nhttps://b.com",
        "https://a.com\n\nhttps://b.com\r\n\r\n", "앞\r\n[제목](https://a.com)\r\n뒤\r\n", "앞\n\n\n  [제목](HTTPS://a.com) \n\n\n뒤",
        "🏋️‍♀️\n[](https://a.com)\n🔥", "[화요일: 분절 연습] 좌/우 각 1회\n(https://a.com)",
    ])
    func 고치지_않으면_글이_그대로다(text: String) {
        #expect(Array(NoteDocument(text).string.unicodeScalars) == Array(text.unicodeScalars))
        #expect(NoteDocument(text).passages.count == NoteDocument(text).cards.count + 1)
    }

    @Test func 한_줄_전체가_링크인_줄만_카드로_나눈다() {
        let document = NoteDocument(note)
        #expect(document.cards.map(\.title) == ["가이드", ""])
        #expect(document.cards.map(\.url.absoluteString) == ["https://youtu.be/abc", "https://b.com/2"])
        #expect(document.passages.map(\.text) == ["준비", "마무리 https://a.com/1 참고", ""])
    }

    @Test(arguments: [
        "[화요일: 분절 연습] 좌/우 각 1회", "[월요일: 고중량 & 풀 강화] 76%; 훅그립", "[휴식](2분)", "[메일](mailto:me@example.com)",
        "[영상](https://a.com) 참고", "[가](https://a.com) [나](https://b.com)", "참고: https://a.com", "https://a.com 참고",
        "https://a.com를", "youtu.be/abc", "[영상](youtube://abc)", "**굵게**", "- https://a.com",
    ])
    func 링크가_아닌_줄은_글로_둔다(text: String) {
        #expect(NoteCard(line: text) == nil)
        #expect(text.showingCardTitles == text)
        #expect(text.spellingOutCards == text)
        #expect(String(text.linkingCards.characters) == text)
    }

    @Test(arguments: [
        ("[하체] 스쿼트 (저속)", "https://a.com"), ("가이드", "https://ko.wikipedia.org/wiki/A_(b)"), ("a](https://x.com", "https://a.com/x)"),
        ("", "https://a.com/x."), ("", "https://a.com/?q=[1]"), ("", "https://a.com"), (" 첫 줄\n둘째 줄 ", "https://a.com/스쿼트"),
    ])
    func 제목과_주소의_괄호를_그대로_다시_읽는다(title: String, address: String) throws {
        let card = NoteCard(title: title, url: try #require(NoteCard.url(from: address)))
        let read = try #require(NoteCard(line: card.line))
        #expect(!card.line.contains("\n"))
        #expect(read.title == card.title)
        #expect(read.line == card.line)
        #expect(NoteDocument("앞\n\(card.line)\n뒤").cards == [read])
    }

    @Test(arguments: [
        ("youtu.be/abc", "https://youtu.be/abc"), (" http://example.com\n", "http://example.com"),
        ("example.com:8080/x", "https://example.com:8080/x"),
    ])
    func 스킴이_없으면_https를_붙인다(address: String, expected: String) {
        #expect(NoteCard.url(from: address)?.absoluteString == expected)
    }

    @Test(arguments: [
        "", "가이드", "https://", "https://가이드", "youtu.be/a b", "ftp://example.com", "youtube://abc",
        "mailto:me@example.com", "tel:010-1234-5678", "javascript:alert(1)",
    ])
    func 웹_주소가_아니면_카드로_만들_수_없다(address: String) {
        #expect(NoteCard.url(from: address) == nil)
    }

    @Test(arguments: [
        ("앞뒤", 0, "LINK\n앞뒤"), ("앞뒤", 1, "앞\nLINK\n뒤"), ("앞뒤", 2, "앞뒤\nLINK"), ("", 0, "LINK"),
        ("앞\n뒤", 1, "앞\nLINK\n뒤"), ("앞\n뒤", 2, "앞\nLINK\n뒤"), ("🏋️‍♀️뒤", 1, "🏋️‍♀️\nLINK\n뒤"),
    ])
    func 커서_위치에서_글을_나눠_카드를_넣는다(text: String, offset: Int, expected: String) {
        var document = NoteDocument(text)
        let id = document.passages[0].id
        let next = document.insert(card, into: id, at: text.index(text.startIndex, offsetBy: offset))
        #expect(document.string == expected.replacing("LINK", with: card.line))
        #expect(document.passages.map(\.id) == [id, next])
    }

    @Test func 카드_사이에도_넣고_앞뒤에_글을_이어_쓴다() {
        var document = NoteDocument("https://a.com\nhttps://b.com")
        let middle = document.passages[1].id
        let next = document.insert(card, into: middle, at: nil)
        #expect(document.string == "https://a.com\n\(card.line)\nhttps://b.com")
        document.setText("처음", of: document.passages[0].id)
        document.setText("가운데", of: next)
        #expect(document.string == "처음\nhttps://a.com\n\(card.line)\n가운데\nhttps://b.com")
        // 입력하던 글이 없으면 맨 끝에 넣는다.
        let last = document.insert(card, into: nil, at: nil)
        document.setText("끝", of: last)
        #expect(document.string.hasSuffix("https://b.com\n\(card.line)\n끝"))
    }

    @Test func 카드를_지우면_앞뒤_글을_합친다() {
        var document = NoteDocument(note)
        document.removeCard(at: 0)
        #expect(document.string == "준비\n마무리 https://a.com/1 참고\nhttps://b.com/2")
        document.removeCard(at: 0)
        #expect(document.string == "준비\n마무리 https://a.com/1 참고")
        #expect(document.passages.count == 1)
        var only = NoteDocument("https://a.com")
        only.removeCard(at: 0)
        #expect(only.string == "")
    }

    @Test func 카드가_없는_곳에서는_제목이나_주소만_보여_준다() {
        #expect(note.showingCardTitles == "준비\n가이드\n마무리 https://a.com/1 참고\nhttps://b.com/2")
        let linked = note.linkingCards
        #expect(String(linked.characters) == note.showingCardTitles)
        #expect(linked.runs.compactMap(\.link?.absoluteString) == ["https://youtu.be/abc", "https://a.com/1", "https://b.com/2"])
        let log = WorkoutLog(date: day, exercise: "백스쿼트", plan: note, result: "[영상](https://a.com)")
        #expect(log.exportNotes == "상태: 완료\n계획: 준비\n가이드 https://youtu.be/abc\n마무리 https://a.com/1 참고\nhttps://b.com/2\n결과: 영상 https://a.com")
    }

    @Test func CSV와_계획_파일에_본문_그대로_담는다() throws {
        let log = WorkoutLog(date: day, exercise: "백스쿼트", plan: note, result: "[영상](https://secret.com)")
        let context = try makeContext()
        try CSVImport(text: CSVFile(logs: [log]).text, context: context).save(in: context)
        let restored = try #require(try context.fetch(FetchDescriptor<WorkoutLog>()).first)
        #expect([restored.plan, restored.result] == [log.plan, log.result])

        let data = try PlanFile(logs: [log]).encoded()
        #expect(try PlanFile(data: data).plans[0].plan == note)
        #expect(!String(decoding: data, as: UTF8.self).contains("secret"))
    }
}
