//

import Foundation

enum CSV {
    struct UnclosedQuoteError: Error {}

    /// 쉼표로 나눈 텍스트를 행과 칸으로 나눈다. 따옴표로 감싼 칸의 쉼표, 따옴표, 줄바꿈은 그대로 둔다.
    /// 스프레드시트에서 셀을 복사한 텍스트처럼 탭으로 나눈 텍스트는 `separator`에 탭을 넘긴다.
    static func parse(_ text: String, separator: Unicode.Scalar = ",") throws -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = String.UnicodeScalarView()
        var isQuoted = false
        let scalars = Array(text.unicodeScalars)
        var index = 0

        func endField() {
            row.append(String(field))
            field = String.UnicodeScalarView()
        }
        func endRow() {
            endField()
            rows.append(row)
            row = []
        }

        while index < scalars.count {
            let scalar = scalars[index]
            let next = index + 1 < scalars.count ? scalars[index + 1] : nil
            index += 1

            if isQuoted {
                if scalar != "\"" {
                    field.append(scalar)
                } else if next == "\"" {
                    field.append(scalar)
                    index += 1
                } else {
                    isQuoted = false
                }
                continue
            }
            switch scalar {
            case "\"" where field.isEmpty:
                isQuoted = true
            case separator:
                endField()
            case "\r", "\n":
                if scalar == "\r", next == "\n" { index += 1 }
                endRow()
            default:
                field.append(scalar)
            }
        }
        if isQuoted { throw UnclosedQuoteError() }
        if !row.isEmpty || !field.isEmpty { endRow() }
        return rows
    }

    /// `parse(_:)`로 다시 읽을 수 있는 텍스트를 만든다.
    static func text(from rows: [[String]]) -> String {
        rows.map { $0.map { escaped($0) }.joined(separator: ",") + "\r\n" }.joined()
    }

    private static func escaped(_ field: String) -> String {
        guard field.unicodeScalars.contains(where: { ",\"\r\n".unicodeScalars.contains($0) }) else { return field }
        return "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
