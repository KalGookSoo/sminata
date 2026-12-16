//

import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// 1RM 기록 하나를 앱 아이콘과 같은 원소 칸 디자인으로 그린 9:16 이미지.
struct PRCard: View {
    let exercise: String
    let load: String
    let date: Date
    /// 직전 기록의 부하. 없으면 `nil`이다.
    let previousLoad: String?

    /// - Parameter records: 한 종목의 기록. 최신 달성일부터 정렬되어 있다.
    init(record: OneRepMax, in records: [OneRepMax]) {
        exercise = record.exercise.trimmingCharacters(in: .whitespacesAndNewlines)
        load = record.load.trimmingCharacters(in: .whitespacesAndNewlines)
        date = record.date
        previousLoad = records.firstIndex { $0.id == record.id }
            .flatMap { records.dropFirst($0 + 1).first?.load.trimmingCharacters(in: .whitespacesAndNewlines) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: PRCardStyle.spacing) {
            Text(exercise)
                .font(.system(size: PRCardStyle.exerciseSize, weight: .semibold))
                .frame(maxWidth: .infinity, maxHeight: PRCardStyle.exerciseHeight, alignment: .topLeading)
            // 아이콘의 원소 기호와 원자량 자리에 부하와 1RM을 놓는다.
            VStack(spacing: 0) {
                Text(load)
                    .font(.system(size: PRCardStyle.loadSize, weight: .semibold))
                    .multilineTextAlignment(.center)
                Text("1RM")
                    .font(.system(size: PRCardStyle.unitSize, weight: .medium))
                    .foregroundStyle(PRCardStyle.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(alignment: .leading, spacing: PRCardStyle.spacing / 2) {
                if let previousLoad {
                    Text("이전 \(previousLoad)")
                        .frame(maxHeight: PRCardStyle.previousHeight, alignment: .bottomLeading)
                }
                HStack {
                    Text(date, format: .dateTime.year().month().day())
                    Spacer()
                    Text("Sm")
                }
            }
            .font(.system(size: PRCardStyle.captionSize, weight: .medium))
            .foregroundStyle(PRCardStyle.secondary)
        }
        // 긴 종목이나 부하는 자르지 않고 글자를 줄인다.
        .minimumScaleFactor(0.05)
        .monospacedDigit()
        .foregroundStyle(.white)
        .padding(PRCardStyle.padding)
        .frame(width: PRCardStyle.cellSize.width, height: PRCardStyle.cellSize.height)
        .background(PRCardStyle.cell, in: .rect(cornerRadius: PRCardStyle.cornerRadius))
        .frame(width: PRCardStyle.size.width, height: PRCardStyle.size.height)
        .background(PRCardStyle.background)
        // 기기 설정과 관계없이 같은 이미지가 되도록 고정한다.
        .environment(\.colorScheme, .light)
        .environment(\.dynamicTypeSize, .large)
        .environment(\.legibilityWeight, .regular)
        .environment(\.locale, Locale(identifier: "ko_KR"))
        .environment(\.layoutDirection, .leftToRight)
    }

    /// 1080×1920 PNG.
    func png() -> Data? {
        let renderer = ImageRenderer(content: self)
        renderer.scale = PRCardStyle.scale
        renderer.isOpaque = true
        guard let image = renderer.cgImage else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }
}

/// 공유 시트로 보낼 카드 이미지.
nonisolated struct PRCardImage: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.data }
            .suggestedFileName("1RM.png")
    }
}
