//

import Foundation

/// 한 종목의 성장 그래프에 그릴 값.
struct Growth {
    struct Point: Equatable {
        let date: Date
        let weight: Weight
    }

    /// 이보다 많이 반복한 일정은 오차가 커서 추정에 쓰지 않는다.
    static let maximumReps = 10

    /// 지난 날짜부터. 단위는 무게를 읽을 수 있는 가장 최근 기록의 단위로 맞춘다.
    let points: [Point]
    /// 성공한 일정으로 추정한 1RM. 지난 날짜부터 하루에 하나씩이고, 단위는 `points`와 같다.
    let estimates: [Point]
    /// 단위 없이 숫자만 적어 뺀 기록의 수.
    let missingUnitCount: Int
    /// 그 밖에 무게로 읽을 수 없어 뺀 기록의 수.
    let unreadableCount: Int

    /// - Parameters:
    ///   - records: 한 종목의 기록. 최신 달성일부터 정렬되어 있다.
    ///   - logs: 같은 종목의 일정. 순서는 상관없다.
    init(records: [OneRepMax], logs: [WorkoutLog] = []) {
        let readable = records.compactMap { record in
            Weight(load: record.load).map { Point(date: record.date, weight: $0) }
        }
        let estimated = logs.compactMap { log in
            Self.estimate(log).map { Point(date: log.date, weight: $0) }
        }
        let unit = readable.first?.weight.unit ?? estimated.max { $0.date < $1.date }?.weight.unit ?? .kg
        points = readable.reversed().map { Point(date: $0.date, weight: $0.weight.converted(to: unit)) }
        estimates = Dictionary(grouping: estimated, by: \.date)
            .compactMap { date, points in
                points.map { $0.weight.converted(to: unit) }
                    .max { $0.value < $1.value }
                    .map { Point(date: date, weight: $0) }
            }
            .sorted { $0.date < $1.date }
        missingUnitCount = records.count { Weight.isMissingUnit($0.load) }
        unreadableCount = records.count - readable.count - missingUnitCount
    }

    /// 성공하지 않았거나 부하와 횟수를 숫자 하나로 읽을 수 없으면 `nil`이다.
    private static func estimate(_ log: WorkoutLog) -> Weight? {
        guard log.status == .success,
              let weight = Weight(load: log.load), weight.value > 0,
              let match = log.reps.wholeMatch(of: /\s*(\d+)\s*회?\s*/),
              let reps = Int(match.1), (1...maximumReps).contains(reps)
        else { return nil }
        return weight.estimatedOneRepMax(reps: reps)
    }
}
