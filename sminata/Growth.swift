//

import Foundation

/// 한 종목의 성장 그래프에 그릴 값.
struct Growth {
    struct Point: Equatable {
        let date: Date
        let weight: Weight
    }

    /// 지난 날짜부터. 단위는 무게를 읽을 수 있는 가장 최근 기록의 단위로 맞춘다.
    let points: [Point]
    /// 단위 없이 숫자만 적어 뺀 기록의 수.
    let missingUnitCount: Int
    /// 그 밖에 무게로 읽을 수 없어 뺀 기록의 수.
    let unreadableCount: Int

    /// - Parameter records: 한 종목의 기록. 최신 달성일부터 정렬되어 있다.
    init(records: [OneRepMax]) {
        let readable = records.compactMap { record in
            Weight(load: record.load).map { Point(date: record.date, weight: $0) }
        }
        let unit = readable.first?.weight.unit ?? .kg
        points = readable.reversed().map { Point(date: $0.date, weight: $0.weight.converted(to: unit)) }
        missingUnitCount = records.count { Weight.isMissingUnit($0.load) }
        unreadableCount = records.count - readable.count - missingUnitCount
    }
}
