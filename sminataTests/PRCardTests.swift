//

import Foundation
import ImageIO
import SwiftData
import SwiftUI
import Testing
@testable import sminata

@MainActor
struct PRCardTests {
    private let day = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 1, day: 5).date!

    private func record(_ load: String, after days: Double, exercise: String = "백스쿼트") -> OneRepMax {
        OneRepMax(date: day.addingTimeInterval(days * 86400), exercise: exercise, load: load)
    }

    @Test func 직전_기록의_부하를_함께_담는다() {
        let records = [record("105kg", after: 2), record("100kg", after: 1), record("95kg", after: 0)]
        let previousLoads: [String?] = records.map { PRCard(record: $0, in: records).previousLoad }
        #expect(previousLoads == ["100kg", "95kg", nil])
    }

    @Test func 스토리_비율의_같은_이미지를_만든다() throws {
        let long = String(repeating: "아주 긴 종목 이름 ", count: 8)
        let records = [record("120kg", after: 1), record("117.5kg", after: 0)]
        let longRecord = record("벨트 착용 120kg + 체인 10kg, 일시 정지 2초", after: 3, exercise: long)
        for card in [PRCard(record: records[0], in: records), PRCard(record: longRecord, in: [longRecord])] {
            let data = try #require(card.png())
            #expect(data == card.png())
            let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
            let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
            #expect(image.width == 1080)
            #expect(image.height == 1920)
        }
    }

    @Test func 달성일이_가장_늦은_기록을_추가했을_때만_최신이다() throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let context = ModelContext(try ModelContainer(for: WorkoutLog.self, OneRepMax.self, configurations: configuration))
        func add(_ load: String, after days: Double, exercise: String = "백스쿼트") throws -> Bool {
            let record = record(load, after: days, exercise: exercise)
            context.insert(record)
            try context.save()
            return try record.isLatest(in: context)
        }
        #expect(try add("100kg", after: 10))
        #expect(try !add("120kg", after: 9))
        // 무게가 줄어도, 같은 날이어도 나중에 작성했으면 최신이다.
        #expect(try add("90kg", after: 10, exercise: "백스쿼트 "))
        #expect(try add("140kg", after: 0, exercise: "데드리프트"))
    }
}
