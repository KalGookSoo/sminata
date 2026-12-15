//

import SwiftData

extension ModelContext {
    /// 삭제하고 바로 저장한다. 저장하지 못하면 삭제를 되돌리고 오류를 던진다.
    func deleteAndSave(_ models: [some PersistentModel]) throws {
        models.forEach(delete)
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
