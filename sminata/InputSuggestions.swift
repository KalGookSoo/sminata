//

import Foundation

enum InputSuggestions {
    /// 이전에 쓴 값 가운데 입력한 텍스트가 들어간 것을 최대 3개 고른다. 받은 순서를 유지하고 같은 값은 한 번만 넣는다.
    /// 입력이 비었거나 이전에 쓴 값과 똑같으면 고르지 않는다.
    static func matching(_ input: String, in history: [String]) -> [String] {
        let input = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if input.isEmpty { return [] }
        var suggestions: [String] = []
        for value in history {
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if value == input { return [] }
            if suggestions.count == 3 || suggestions.contains(value) { continue }
            guard value.localizedStandardContains(input) else { continue }
            suggestions.append(value)
        }
        return suggestions
    }
}
