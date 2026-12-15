//

import Foundation
import HealthKit
import Testing
@testable import sminata

@MainActor
struct HealthExporterTests {

    @Test func 같은_날짜는_같은_식별자와_더_높은_버전을_쓴다() throws {
        let calendar = Calendar.current
        let morning = try #require(calendar.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 7)))
        let evening = try #require(calendar.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 23)))
        let first = HealthExporter.metadata(start: morning, now: evening)
        let second = HealthExporter.metadata(start: evening, now: evening.addingTimeInterval(1))

        #expect(first[HKMetadataKeySyncIdentifier] as? String == "sminata-2026-01-05")
        #expect(second[HKMetadataKeySyncIdentifier] as? String == "sminata-2026-01-05")
        let firstVersion = try #require(first[HKMetadataKeySyncVersion] as? Int)
        let secondVersion = try #require(second[HKMetadataKeySyncVersion] as? Int)
        #expect(firstVersion < secondVersion)
    }

#if targetEnvironment(simulator)
    // HealthKit Capability를 추가하고 시뮬레이터에서 앱에 운동 쓰기 권한을 준 경우에만 실행한다.
    @Test(.enabled(if: HKHealthStore().authorizationStatus(for: .workoutType()) == .sharingAuthorized))
    func 같은_날짜를_다시_내보내면_운동이_한_건만_남는다() async throws {
        let exporter = HealthExporter()
        let start = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 1, day: 5, hour: 7)))

        // 앱이 직접 쓴 운동은 읽기 권한 없이도 조회할 수 있다.
        func workouts() async throws -> [HKWorkout] {
            let predicate = HKQuery.predicateForObjects(
                withMetadataKey: HKMetadataKeySyncIdentifier, allowedValues: ["sminata-2026-01-05"]
            )
            return try await HKSampleQueryDescriptor(predicates: [.workout(predicate)], sortDescriptors: [])
                .result(for: exporter.store)
        }

        try await exporter.export(start: start, duration: 1800)
        try await Task.sleep(for: .seconds(1.1))
        try await exporter.export(start: start.addingTimeInterval(3600), duration: 3600)
        let saved = try await workouts()
        #expect(saved.map(\.duration) == [3600])
        #expect(saved.map(\.workoutActivityType) == [.traditionalStrengthTraining])
        try await exporter.store.delete(saved)
    }
#endif
}
