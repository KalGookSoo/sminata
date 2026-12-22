//

import Foundation
import Testing
@testable import sminata

struct NoteLinksTests {

    private func addresses(in text: String) -> [String] {
        text.webLinks.map { String(text[$0.range]) }
    }

    @Test func 문장_중간의_주소를_찾는다() {
        let text = "자세는 https://youtu.be/abc123?t=10 참고"
        #expect(addresses(in: text) == ["https://youtu.be/abc123?t=10"])
        #expect(text.webLinks.first?.url == URL(string: "https://youtu.be/abc123?t=10"))
    }

    @Test func 여러_주소는_순서대로_찾고_카드에는_한_번만_쓴다() {
        let text = "https://a.com/1\nhttp://b.com/2\nhttps://a.com/1"
        #expect(addresses(in: text) == ["https://a.com/1", "http://b.com/2", "https://a.com/1"])
        #expect(text.uniqueWebURLs.map(\.absoluteString) == ["https://a.com/1", "http://b.com/2"])
    }

    @Test(arguments: [
        "https://youtu.be/abc123를 보기", "https://youtu.be/abc123에서", "(https://youtu.be/abc123)",
        "https://youtu.be/abc123.", "(https://youtu.be/abc123).", "https://youtu.be/abc123입니다. 다음",
    ])
    func 주소_뒤의_조사와_문장부호는_뺀다(text: String) {
        #expect(addresses(in: text) == ["https://youtu.be/abc123"])
        #expect(text.uniqueWebURLs.map(\.absoluteString) == ["https://youtu.be/abc123"])
    }

    @Test func 기호로_끝나는_주소와_도메인_뒤의_조사도_뺀다() {
        #expect(addresses(in: "https://youtu.be/abc-를") == ["https://youtu.be/abc-"])
        #expect(addresses(in: "https://example.com에서") == ["https://example.com"])
    }

    @Test func 한글_경로는_그대로_둔다() {
        #expect(addresses(in: "https://ko.wikipedia.org/wiki/스쿼트 읽기") == ["https://ko.wikipedia.org/wiki/스쿼트"])
    }

    @Test(arguments: [
        "", "같은 속도 유지 60kg 5x5", "me@example.com", "mailto:me@example.com", "tel:010-1234-5678",
        "youtube://abc", "ftp://example.com", "youtube.com/watch",
    ])
    func 웹_주소가_아니면_링크로_만들지_않는다(text: String) {
        #expect(text.webLinks.isEmpty)
        #expect(text.linkingWebAddresses == AttributedString(text))
    }

    @Test func 글은_그대로_두고_주소에만_링크를_건다() {
        let text = "🏋️‍♀️🔥 **무겁게**\r\n[영상](x) https://youtu.be/abc 👍🏽\n끝"
        let linked = text.linkingWebAddresses
        #expect(String(linked.characters) == text)
        let links = linked.runs.filter { $0.link != nil }
        #expect(links.map { String(linked[$0.range].characters) } == ["https://youtu.be/abc"])
        #expect(links.first?.link == URL(string: "https://youtu.be/abc"))
    }
}
