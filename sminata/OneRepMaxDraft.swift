//

import Foundation

/// 1RM 작성 화면에서 저장하기 전까지 들고 있는 입력값.
struct OneRepMaxDraft: Equatable {
    var date: Date = Calendar.current.startOfDay(for: .now)
    var exercise = ""
    var load = ""

    var canSave: Bool {
        [exercise, load].allSatisfy { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    init() {}

    init(_ record: OneRepMax) {
        date = record.date
        exercise = record.exercise
        load = record.load
    }

    func apply(to record: OneRepMax) {
        record.date = date
        record.exercise = exercise
        record.load = load
    }
}
