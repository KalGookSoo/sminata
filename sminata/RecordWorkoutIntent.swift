//

import AppIntents
import Foundation

/// 위젯에서 일정의 성공 여부를 기록한다. 위젯은 저장소를 열 수 없으므로 앱 프로세스에서 실행한다.
struct RecordWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "성공 여부 기록"
    static let isDiscoverable = false
    static let authenticationPolicy = IntentAuthenticationPolicy.requiresAuthentication

    @available(anyAppleOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "일정")
    var workoutID: String

    @Parameter(title: "성공")
    var isSuccess: Bool

    @Dependency
    private var recorder: WorkoutRecorder

    init() {}

    init(workoutID: UUID, isSuccess: Bool) {
        self.workoutID = workoutID.uuidString
        self.isSuccess = isSuccess
    }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: workoutID) {
            try await recorder.record(id, isSuccess)
        }
        return .result()
    }
}

/// 기록을 저장하는 방법. 저장소가 있는 앱만 등록한다.
struct WorkoutRecorder: Sendable {
    let record: @MainActor @Sendable (_ id: UUID, _ isSuccess: Bool) async throws -> Void
}
