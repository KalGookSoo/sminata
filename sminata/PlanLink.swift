//

import Foundation

/// 운동계획 파일과 같은 내용을 담은 웹 주소. 내용은 `#` 뒤에 넣으므로 웹 서버로 전송되지 않는다.
nonisolated enum PlanLink {
    enum LinkError: LocalizedError {
        case damaged

        var errorDescription: String? {
            "링크가 잘렸거나 손상되었습니다. 보낸 사람에게 링크나 파일을 다시 받으세요."
        }
    }

    /// 메신저나 브라우저가 긴 주소를 자르지 않도록 정한 글자 수 한도.
    static let maximumLength = 8000

    private static let page = URL.website.appending(path: "plan/")

    /// 링크에 담기에 너무 길면 `nil`이다.
    static func url(for file: PlanFile) throws -> URL? {
        let data = try (file.encoded() as NSData).compressed(using: .zlib) as Data
        let text = data.base64EncodedString()
            .replacing("+", with: "-")
            .replacing("/", with: "_")
            .replacing("=", with: "")
        let url = URL(string: "\(page.absoluteString)#\(text)")!
        return url.absoluteString.count <= maximumLength ? url : nil
    }

    static func file(from url: URL) throws -> PlanFile {
        let text = (url.fragment() ?? "")
            .replacing("-", with: "+")
            .replacing("_", with: "/")
        let padding = String(repeating: "=", count: (4 - text.count % 4) % 4)
        guard let compressed = Data(base64Encoded: text + padding),
              let data = try? (compressed as NSData).decompressed(using: .zlib) as Data
        else { throw LinkError.damaged }
        do {
            return try PlanFile(data: data)
        } catch PlanFile.FileError.damaged {
            throw LinkError.damaged
        }
    }
}
