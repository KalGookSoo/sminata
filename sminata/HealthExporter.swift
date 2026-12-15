//

import Foundation
import HealthKit

/// 하루의 운동을 건강 앱에 근력 강화 운동 한 건으로 저장한다.
struct HealthExporter {
    /// Mac처럼 건강 데이터를 쓸 수 없는 기기에서는 `false`이다.
    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    let store = HKHealthStore()

    /// 처음 부를 때만 시스템이 권한을 묻는다.
    func requestAccess() async throws -> Bool {
        try await store.requestAuthorization(toShare: [.workoutType()], read: [])
        return store.authorizationStatus(for: .workoutType()) == .sharingAuthorized
    }

    func export(start: Date, duration: TimeInterval) async throws {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: nil)
        try await builder.beginCollection(at: start)
        try await builder.addMetadata(Self.metadata(start: start, now: .now))
        try await builder.endCollection(at: start.addingTimeInterval(duration))
        try await builder.finishWorkout()
    }

    /// 같은 날짜를 다시 내보내면 동기화 식별자가 같으므로, 건강 앱이 버전이 높은 새 운동으로 바꾼다.
    static func metadata(start: Date, now: Date) -> [String: Any] {
        let day = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: start)
        return [
            HKMetadataKeySyncIdentifier: String(format: "sminata-%04d-%02d-%02d", day.year!, day.month!, day.day!),
            HKMetadataKeySyncVersion: Int(now.timeIntervalSince1970),
            HKMetadataKeyTimeZone: TimeZone.current.identifier,
            HKMetadataKeyWasUserEntered: true,
        ]
    }
}
