//

import AppIntents
import SwiftData

enum WorkoutIntentError: Error, CustomLocalizedStringResourceConvertible {
    case emptyExercise
    case noWorkouts(Date)
    case noOneRepMax(String)

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .emptyExercise:
            "종목이 비어 있어 일정을 추가하지 못했습니다."
        case .noWorkouts(let date):
            "\(date.formatted(.dateTime.year().month().day()))에 작성한 일정이 없습니다."
        case .noOneRepMax(let exercise):
            "‘\(exercise)’ 종목의 1RM 기록이 없습니다."
        }
    }
}

extension ModelContext {
    /// 앱 화면 없이 일정의 성공 여부를 저장하고 알림과 위젯을 갱신한다. 이미 삭제된 일정이면 위젯만 갱신한다.
    func record(_ id: UUID, isSuccess: Bool) async throws {
        if let log = try fetch(FetchDescriptor<WorkoutLog>(predicate: #Predicate { $0.id == id })).first {
            log.status = isSuccess ? .success : .failure
            do {
                try save()
            } catch {
                rollback()
                throw error
            }
            try await WorkoutReminder.refresh(in: self)
        }
        try WidgetSnapshot.refresh(in: self)
    }
}

struct AddWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "일정 추가"
    static let description = IntentDescription("예정 상태의 일정을 추가합니다.")

    @Parameter(title: "종목", requestValueDialog: "어떤 종목인가요?")
    var exercise: String

    @Parameter(title: "운동일", description: "비워 두면 오늘로 저장합니다.", kind: .date)
    var date: Date?

    @Parameter(title: "부하", default: "")
    var load: String

    @Parameter(title: "횟수", default: "")
    var reps: String

    @Parameter(title: "세트 수", default: "")
    var sets: String

    @Parameter(title: "운동 방식", default: "")
    var method: String

    @Parameter(title: "계획", default: "", inputOptions: .init(multiline: true))
    var plan: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$exercise) 일정 추가") {
            \.$date
            \.$load
            \.$reps
            \.$sets
            \.$method
            \.$plan
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard !exercise.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw WorkoutIntentError.emptyExercise
        }
        let log = WorkoutLog(
            date: date ?? .now, exercise: exercise, load: load, reps: reps, sets: sets, method: method, plan: plan
        )
        let context = ModelContainer.shared.mainContext
        context.insert(log)
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        try await WorkoutReminder.refresh(in: context)
        try WidgetSnapshot.refresh(in: context)
        return .result(dialog: "\(log.date.formatted(.dateTime.month().day())) 일정에 \(exercise)을(를) 추가했습니다.")
    }
}

struct GetWorkoutsIntent: AppIntent {
    static let title: LocalizedStringResource = "특정 날짜의 일정 가져오기"
    static let description = IntentDescription("한 운동일의 일정을 모두 텍스트로 가져옵니다.")

    @Parameter(title: "운동일", kind: .date, requestValueDialog: "며칠의 일정을 가져올까요?")
    var date: Date

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$date)의 일정 가져오기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let logs = try ModelContainer.shared.mainContext.workouts(on: date)
        guard !logs.isEmpty else { throw WorkoutIntentError.noWorkouts(date) }
        let text = WorkoutLog.shareText(of: logs)
        return .result(value: text, dialog: "\(text)")
    }
}

struct GetLatestOneRepMaxIntent: AppIntent {
    static let title: LocalizedStringResource = "종목의 최신 1RM 가져오기"
    static let description = IntentDescription("달성일이 가장 최근인 1RM 기록을 텍스트로 가져옵니다.")

    @Parameter(title: "종목", requestValueDialog: "어떤 종목인가요?")
    var exercise: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$exercise)의 최신 1RM 가져오기")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        guard let record = try ModelContainer.shared.mainContext.latestOneRepMax(of: exercise) else {
            throw WorkoutIntentError.noOneRepMax(exercise)
        }
        let text = record.shareText
        return .result(value: text, dialog: "\(text)")
    }
}

struct SminataShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddWorkoutIntent(),
            phrases: ["\(.applicationName)에 운동 추가", "\(.applicationName) 일정 추가"],
            shortTitle: "일정 추가",
            systemImageName: "square.and.pencil"
        )
        AppShortcut(
            intent: GetWorkoutsIntent(),
            phrases: ["\(.applicationName) 일정 가져오기", "\(.applicationName) 일정 보여 줘"],
            shortTitle: "일정 가져오기",
            systemImageName: "list.bullet"
        )
        AppShortcut(
            intent: GetLatestOneRepMaxIntent(),
            phrases: ["\(.applicationName) 최신 1RM 가져오기", "\(.applicationName) 1RM 알려 줘"],
            shortTitle: "최신 1RM 가져오기",
            systemImageName: "trophy"
        )
    }
}
