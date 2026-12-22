//

import Foundation

/// 계획이나 결과에 적은 글에서 찾은 웹 주소.
nonisolated struct NoteLink: Equatable {
    let range: Range<String.Index>
    let url: URL
}

nonisolated extension String {
    private static let linkDetector = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    /// `http://`나 `https://`로 시작하는 주소를 글에 나온 순서대로 찾는다. 이메일과 전화번호는 뺀다.
    var webLinks: [NoteLink] {
        Self.linkDetector.matches(in: self, range: NSRange(startIndex..., in: self)).compactMap { match in
            guard var range = Range(match.range, in: self),
                  self[range].prefixMatch(of: /https?:\/\//.ignoresCase()) != nil else { return nil }
            // "https://youtu.be/abc를"처럼 띄어 쓰지 않은 조사도 주소로 찾으므로, 영문이나 숫자 바로 뒤의 한글은 뺀다.
            // "/스쿼트"처럼 한글로 된 경로는 그대로 둔다.
            if let particle = self[range].firstMatch(of: /[A-Za-z0-9_\-]([가-힣]+)$/) {
                range = range.lowerBound..<particle.output.1.startIndex
            }
            return URL(string: String(self[range])).map { NoteLink(range: range, url: $0) }
        }
    }

    /// 글 속의 주소를 같은 주소는 한 번만 남긴 목록.
    var uniqueWebURLs: [URL] {
        webLinks.map(\.url).reduce(into: []) { urls, url in
            if !urls.contains(url) { urls.append(url) }
        }
    }

    /// 글은 그대로 두고 웹 주소만 누를 수 있게 한다.
    var linkingWebAddresses: AttributedString {
        var text = AttributedString(self)
        for link in webLinks {
            if let range = Range(link.range, in: text) {
                text[range].link = link.url
            }
        }
        return text
    }
}
