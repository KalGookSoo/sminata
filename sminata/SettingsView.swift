//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var isChoosingFile = false
    @State private var csvImport: CSVImport?
    @State private var importError: String?

    var body: some View {
        Form {
            Section {
                Button("CSV 가져오기", systemImage: "square.and.arrow.down") {
                    isChoosingFile = true
                }
            } footer: {
                Text("구글 시트에서 일지나 1RM 시트를 CSV로 내려받아 고르세요. 저장하기 전에 내용을 확인할 수 있습니다.")
            }
        }
        .formStyle(.grouped)
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [.commaSeparatedText]) { result in
            do {
                csvImport = try CSVImport(data: try Data(securityScoped: try result.get()), context: modelContext)
            } catch {
                importError = error.localizedDescription
            }
        }
        .sheet(item: $csvImport) { csvImport in
            CSVImportView(csvImport: csvImport)
        }
        .alert(
            "파일을 가져오지 못했습니다",
            isPresented: Binding { importError != nil } set: { if !$0 { importError = nil } },
            presenting: importError
        ) { _ in
        } message: { message in
            Text(message)
        }
    }
}

extension Data {
    /// 사용자가 고르거나 연 앱 밖의 파일을 읽는다.
    init(securityScoped url: URL) throws {
        let isAccessing = url.startAccessingSecurityScopedResource()
        defer { if isAccessing { url.stopAccessingSecurityScopedResource() } }
        try self.init(contentsOf: url)
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [WorkoutLog.self, OneRepMax.self], inMemory: true)
}
