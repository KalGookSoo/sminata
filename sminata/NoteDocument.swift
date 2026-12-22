//

import Foundation

/// 계획이나 결과에서 한 줄 전체가 링크인 줄. `[제목](주소)`나 주소만 적은 줄이며, 화면에는 카드로 보여 준다.
nonisolated struct NoteCard: Equatable {
    /// 글에 적은 그대로의 줄.
    let line: String
    let title: String
    let url: URL

    init?(line: String) {
        let text = line.trimmingCharacters(in: .whitespaces)
        if let match = text.wholeMatch(of: /\[(.*)\]\((https?:\/\/.*)\)/.ignoresCase()) {
            // 한 줄에 링크를 여러 개 적은 글은 카드 하나로 읽지 않는다.
            guard !match.1.contains("]("), let url = Self.url(from: String(match.2)) else { return nil }
            self.url = url
            title = match.1.trimmingCharacters(in: .whitespaces)
        } else {
            guard text.lowercased().hasPrefix("http"),
                  text.webLinks.first?.range == text.startIndex..<text.endIndex,
                  let url = Self.url(from: text) else { return nil }
            self.url = url
            title = ""
        }
        self.line = line
    }

    init(title: String, url: URL) {
        self.url = url
        self.title = title.split(whereSeparator: \.isNewline).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
            .replacing("](", with: "] (")
        let address = url.absoluteString.replacing("]", with: "%5D")
        let isPlain = self.title.isEmpty && NoteCard(line: address) != nil
        line = isPlain ? address : "[\(self.title)](\(address))"
    }

    /// 열 수 있는 웹 주소. `https://`를 빼고 적었으면 붙이고, 웹 주소로 읽을 수 없으면 `nil`이다.
    static func url(from address: String) -> URL? {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.contains(where: \.isWhitespace) else { return nil }
        let hasScheme = address.prefixMatch(of: /[A-Za-z][A-Za-z0-9+.\-]*:\/\//) != nil
        guard let url = URL(string: hasScheme ? address : "https://\(address)"),
              ["http", "https"].contains(url.scheme?.lowercased()),
              // "mailto:me@example.com"처럼 다른 종류의 주소를 웹 주소로 읽지 않는다.
              url.user() == nil,
              url.host()?.contains(/[^.]\.[^.]/) == true
        else { return nil }
        return url
    }
}

/// 계획이나 결과를 카드가 되는 줄에서 나눈 것. 고치지 않으면 `string`은 읽은 글과 똑같다.
nonisolated struct NoteDocument {
    /// 카드 앞뒤의 글. 카드와 나누는 줄바꿈은 `text`에 넣지 않는다.
    struct Passage: Identifiable {
        let id = UUID()
        var text = ""
        fileprivate var before = ""
        fileprivate var after = ""
    }

    enum Piece {
        case text(String)
        case card(NoteCard)
    }

    /// 항상 카드보다 하나 많아서, 카드의 앞뒤에는 비어 있더라도 글이 있다.
    private(set) var passages: [Passage] = []
    private(set) var cards: [NoteCard] = []

    init(_ string: String) {
        var text = ""
        var start = string.startIndex
        while true {
            let end = string[start...].firstIndex(where: \.isNewline) ?? string.endIndex
            let line = String(string[start..<end])
            if let card = NoteCard(line: line) {
                appendPassage(text, endsAtCard: true)
                cards.append(card)
                text = ""
            } else {
                text += line
            }
            guard end < string.endIndex else { break }
            text.append(string[end])
            start = string.index(after: end)
        }
        appendPassage(text, endsAtCard: false)
    }

    private mutating func appendPassage(_ text: String, endsAtCard: Bool) {
        var passage = Passage(text: text)
        if !passages.isEmpty { passage.before = passage.text.removeFirstNewline() }
        if endsAtCard { passage.after = passage.text.removeLastNewline() }
        passages.append(passage)
    }

    /// 이어 붙이면 원래 글이 되는 조각.
    var pieces: [Piece] {
        var pieces: [Piece] = []
        for (index, passage) in passages.enumerated() {
            // 카드는 한 줄을 차지해야 하므로 새로 적은 글과는 줄을 바꿔 나눈다.
            let newline = passage.text.isEmpty ? "" : "\n"
            var text = passage.text
            if index > 0 { text = (passage.before.isEmpty ? newline : passage.before) + text }
            if index < cards.count { text += passage.after.isEmpty ? newline : passage.after }
            if text.isEmpty && index > 0 && index < cards.count { text = "\n" }
            pieces.append(.text(text))
            if index < cards.count { pieces.append(.card(cards[index])) }
        }
        return pieces
    }

    var string: String { string { $0.line } }

    /// 카드가 되는 줄만 바꾼 글.
    func string(replacingCards replacement: (NoteCard) -> String) -> String {
        pieces.map { piece in
            switch piece {
            case .text(let text): text
            case .card(let card): replacement(card)
            }
        }
        .joined()
    }

    func text(of id: Passage.ID) -> String {
        passages.first { $0.id == id }?.text ?? ""
    }

    mutating func setText(_ text: String, of id: Passage.ID) {
        guard let index = passages.firstIndex(where: { $0.id == id }) else { return }
        passages[index].text = text
    }

    /// 글을 `position`에서 나눠 사이에 카드를 넣는다. 넣을 글이나 위치가 없으면 맨 끝에 넣는다.
    /// - Returns: 카드 다음 글.
    mutating func insert(_ card: NoteCard, into id: Passage.ID?, at position: String.Index?) -> Passage.ID {
        let index = passages.firstIndex { $0.id == id } ?? passages.count - 1
        let text = passages[index].text
        let position = min(position ?? text.endIndex, text.endIndex)
        var next = Passage(text: String(text[position...]), after: passages[index].after)
        next.before = next.text.removeFirstNewline()
        passages[index].text = String(text[..<position])
        passages[index].after = passages[index].text.removeLastNewline()
        passages.insert(next, at: index + 1)
        cards.insert(card, at: index)
        return next.id
    }

    mutating func replaceCard(at index: Int, with card: NoteCard) {
        cards[index] = card
    }

    /// 카드를 지우고 앞뒤 글을 하나로 합친다.
    mutating func removeCard(at index: Int) {
        let next = passages.remove(at: index + 1)
        cards.remove(at: index)
        passages[index].text = [passages[index].text, next.text].filter { !$0.isEmpty }.joined(separator: "\n")
        passages[index].after = next.after
    }
}

private nonisolated extension String {
    mutating func removeFirstNewline() -> String {
        first?.isNewline == true ? String(removeFirst()) : ""
    }

    mutating func removeLastNewline() -> String {
        last?.isNewline == true ? String(removeLast()) : ""
    }
}

nonisolated extension String {
    /// 카드를 보여 주지 않는 곳에 쓰는 글. 링크 줄은 제목만, 제목이 없으면 주소만 보여 준다.
    var showingCardTitles: String {
        NoteDocument(self).string { $0.title.isEmpty ? $0.line : $0.title }
    }

    /// 다른 앱에 보낼 글. 링크 줄을 "제목 주소"로 풀어 쓴다.
    var spellingOutCards: String {
        NoteDocument(self).string { $0.title.isEmpty ? $0.line : "\($0.title) \($0.url.absoluteString)" }
    }

    /// 글 속 주소와 링크 줄의 제목을 누를 수 있게 한다.
    var linkingCards: AttributedString {
        NoteDocument(self).pieces.reduce(into: AttributedString()) { text, piece in
            switch piece {
            case .text(let string):
                text += string.linkingWebAddresses
            case .card(let card):
                var title = AttributedString(card.title.isEmpty ? card.line : card.title)
                title.link = card.url
                text += title
            }
        }
    }
}
