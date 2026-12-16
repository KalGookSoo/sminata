//

import SwiftUI
import SwiftData

/// CSV에서 읽은 내용을 저장하기 전에 확인하는 화면.
struct CSVImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let csvImport: CSVImport

    @State private var isSaveFailed = false

    var body: some View {
        NavigationStack {
            Form {
                Section(csvImport.kind.title) {
                    count("추가", csvImport.addedCount)
                    count("건너뜀", csvImport.skippedCount)
                    count("오류", csvImport.errors.count)
                }
                if csvImport.skippedCount > 0 {
                    Section {
                        Text("이미 가져온 항목은 건너뜁니다.")
                            .foregroundStyle(.secondary)
                    }
                }
                if !csvImport.errors.isEmpty {
                    Section("가져오지 않는 행") {
                        ForEach(csvImport.errors, id: \.row) { error in
                            VStack(alignment: .leading, spacing: Spacing.small) {
                                Text("\(error.row)행").font(.headline)
                                Text(error.reason).foregroundStyle(.secondary)
                            }
                            .monospacedDigit()
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("CSV 가져오기")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("추가", action: save)
                        .disabled(csvImport.addedCount == 0)
                }
            }
            .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
        }
#if os(macOS)
        .frame(minWidth: 420, minHeight: 360)
#endif
    }

    private func count(_ title: String, _ value: Int) -> some View {
        LabeledContent(title) {
            Text("\(value)개").monospacedDigit()
        }
    }

    private func save() {
        do {
            try csvImport.save(in: modelContext)
            dismiss()
        } catch {
            isSaveFailed = true
        }
    }
}
