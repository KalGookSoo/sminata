//

import Foundation

/// 계획이나 결과에 제목과 주소를 나눠 붙인 링크. 한 줄에 하나씩 "제목 주소"로 저장하고, 제목이 없으면 주소만 적는다.
nonisolated struct WorkoutLink: Identifiable, Equatable {
    let id = UUID()
    var title = ""
    var address = ""

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.title == rhs.title && lhs.address == rhs.address
    }

    var isEmpty: Bool {
        (title + address).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// 열 수 있는 웹 주소. `https://`를 빼고 적었으면 붙이고, 웹 주소로 읽을 수 없으면 `nil`이다.
    var url: URL? {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        // 저장할 때 마지막 공백 뒤를 주소로 읽으므로 주소에는 공백이 없어야 한다.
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

nonisolated extension WorkoutLink {
    /// 저장한 글을 줄마다 나눠 읽는다. 줄의 마지막 공백 뒤가 주소다.
    static func links(in text: String) -> [WorkoutLink] {
        text.split(whereSeparator: \.isNewline).compactMap { line in
            let line = line.trimmingCharacters(in: .whitespaces)
            guard let space = line.lastIndex(where: \.isWhitespace) else {
                return line.isEmpty ? nil : WorkoutLink(address: line)
            }
            return WorkoutLink(
                title: line[..<space].trimmingCharacters(in: .whitespaces), address: String(line[line.index(after: space)...])
            )
        }
    }

    /// 저장할 글. 빈 링크는 뺀다.
    static func text(of links: [WorkoutLink]) -> String {
        links.compactMap { link in
            guard let url = link.url else { return nil }
            let title = link.title.split(whereSeparator: \.isNewline).joined(separator: " ").trimmingCharacters(in: .whitespaces)
            return title.isEmpty ? url.absoluteString : "\(title) \(url.absoluteString)"
        }
        .joined(separator: "\n")
    }

    /// 빈 링크를 빼고 모두 열 수 있는 주소인지.
    static func canSave(_ links: [WorkoutLink]) -> Bool {
        links.allSatisfy { $0.isEmpty || $0.url != nil }
    }

    /// 카드로 보여 줄 링크. 직접 붙인 링크에 이어 글에서 찾은 주소를 넣고, 같은 주소는 앞의 것만 남긴다.
    static func cards(links: String, note: String) -> [(title: String, url: URL)] {
        let attached = Self.links(in: links).compactMap { link in link.url.map { (title: link.title, url: $0) } }
        return (attached + note.webLinks.map { (title: "", url: $0.url) }).reduce(into: []) { cards, card in
            if !cards.contains(where: { $0.url == card.url }) { cards.append(card) }
        }
    }
}
