//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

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
            Section {
                CSVExportButton(title: "운동일지 CSV 내보내기", file: CSVFile(logs: logs))
                    .disabled(logs.isEmpty)
                CSVExportButton(title: "1RM CSV 내보내기", file: CSVFile(records: records))
                    .disabled(records.isEmpty)
            } footer: {
                Text("저장된 내용 전체를 가져오기와 같은 형식의 파일로 만듭니다.")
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

/// iPhone과 iPad에서는 공유 시트를, 공유 시트에 저장 메뉴가 없는 Mac에서는 저장 창을 연다.
private struct CSVExportButton: View {
    let title: String
    let file: CSVFile

#if os(macOS)
    @State private var isSaving = false
    @State private var isSaveFailed = false

    var body: some View {
        Button(title, systemImage: "square.and.arrow.up") {
            isSaving = true
        }
        .fileExporter(
            isPresented: $isSaving, item: file, contentTypes: [.commaSeparatedText], defaultFilename: file.name
        ) { result in
            if case .failure = result { isSaveFailed = true }
        }
        .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
    }
#else
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        ShareLink(title, item: file, preview: SharePreview(file.name))
            // 목록 안의 ShareLink는 쓸 수 없을 때도 흐려지지 않는다.
            .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
    }
#endif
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
