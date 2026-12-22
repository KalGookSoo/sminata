//

import Foundation
import SwiftData
import SwiftUI

extension ModelContext {
    /// 여러 기기에서 같은 파일을 동기화 전에 가져와 겹친 기록을 하나만 남기고 지운다.
    /// 식별자가 같아도 내용이 다르면 한쪽을 고친 것일 수 있으므로 지우지 않는다.
    func deleteDuplicates() throws {
        let logs = Self.duplicates(in: try fetch(FetchDescriptor<WorkoutLog>()), id: \.id) { log in
            log.sheetID == nil && log.shareID == nil
                ? nil
                : [
                    log.sheetID, log.shareID, "\(log.storedDay)", log.exercise, log.load, log.reps, log.sets,
                    log.method, log.plan, log.result, log.planLinks, log.resultLinks, log.statusRawValue,
                ]
        }
        let records = Self.duplicates(in: try fetch(FetchDescriptor<OneRepMax>()), id: \.id) { record in
            record.sheetID.map { [$0, "\(record.storedDay)", record.exercise, record.load] }
        }
        if logs.isEmpty && records.isEmpty { return }
        logs.forEach(delete)
        records.forEach(delete)
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }

    /// 어느 기기에서 지워도 같은 기록이 남도록 `id`가 가장 앞선 것을 남긴다.
    private static func duplicates<Model>(in models: [Model], id: (Model) -> UUID, key: (Model) -> [String?]?) -> [Model] {
        Dictionary(grouping: models, by: key)
            .filter { $0.key != nil }
            .flatMap { $0.value.sorted { id($0).uuidString < id($1).uuidString }.dropFirst() }
    }
}

private struct DuplicateRemover: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Query private var logs: [WorkoutLog]
    @Query private var records: [OneRepMax]

    func body(content: Content) -> some View {
        // 다른 기기의 기록이 동기화되어 개수가 바뀔 때마다 확인한다.
        content.task(id: [logs.count, records.count]) { try? modelContext.deleteDuplicates() }
    }
}

extension View {
    /// 동기화로 겹친 기록을 지운다.
    func removesDuplicates() -> some View {
        modifier(DuplicateRemover())
    }
}
