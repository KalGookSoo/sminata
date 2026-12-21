//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#else
import UIKit
#endif
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
    @Query(sort: OneRepMax.listOrder)
    private var records: [OneRepMax]

    @State private var isChoosingFile = false
    @State private var csvImport: CSVImport?
    @State private var importError: String?

    @AppStorage(WorkoutReminder.isEnabledKey) private var isReminderEnabled = false
    @State private var isReminderDenied = false

    var body: some View {
        Form {
            Section {
                Button("CSV 가져오기", systemImage: "square.and.arrow.down") {
                    isChoosingFile = true
                }
                Button("클립보드에서 가져오기", systemImage: "doc.on.clipboard", action: importClipboard)
                CSVExportButton(title: "일정 템플릿 내려받기", systemImage: "doc", file: CSVFile(template: .workouts))
                CSVExportButton(title: "성장 기록 템플릿 내려받기", systemImage: "doc", file: CSVFile(template: .oneRepMax))
            } footer: {
                Text("""
                템플릿에 일정이나 성장 기록을 적어 CSV로 저장한 뒤 고르세요. 머리글을 포함해 CSV 텍스트나 스프레드시트의 셀을 복사했다면 클립보드에서 가져올 수 있습니다. 저장하기 전에 내용을 확인할 수 있습니다.
                운동일시는 2026. 1. 5 형식으로, 성공여부는 성공, 실패 또는 빈칸으로 적습니다.
                """)
            }
            .rowButtonStyle()
            Section {
                CSVExportButton(title: "일정 CSV 내보내기", file: CSVFile(logs: logs))
                    .disabled(logs.isEmpty)
                CSVExportButton(title: "성장 기록 CSV 내보내기", file: CSVFile(records: records))
                    .disabled(records.isEmpty)
                CSVCopyButton(title: "일정 CSV 복사", file: CSVFile(logs: logs))
                    .disabled(logs.isEmpty)
                CSVCopyButton(title: "성장 기록 CSV 복사", file: CSVFile(records: records))
                    .disabled(records.isEmpty)
            } footer: {
                Text("저장된 내용 전체를 가져오기와 같은 형식의 파일로 만들거나 클립보드에 복사합니다.")
            }
            .rowButtonStyle()
            Section {
                Toggle("일정 알림", isOn: Binding { isReminderEnabled } set: { setReminder($0) })
            } footer: {
                Text("예정일 오전 8시에 알리고, 결과가 없으면 다음 날 오전 9시에 한 번 더 알립니다. 이 기기에만 적용됩니다.")
            }
            Section {
                NavigationLink {
                    AboutView()
                } label: {
                    LabeledContent {
                        Text(Bundle.main.versionText)
                    } label: {
                        Label("앱 정보", systemImage: "info.circle")
                    }
                }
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
            "가져오지 못했습니다",
            isPresented: Binding { importError != nil } set: { if !$0 { importError = nil } },
            presenting: importError
        ) { _ in
        } message: { message in
            Text(message)
        }
        .alert("알림 권한이 없습니다", isPresented: $isReminderDenied) {
        } message: {
            Text("시스템 설정의 알림에서 Sminata를 허용하세요.")
        }
    }

    private func importClipboard() {
        guard let text = Clipboard.text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            importError = Clipboard.hasText
                ? "클립보드를 읽지 못했습니다. 붙여넣기를 허용하지 않았다면 다시 눌러 허용하세요."
                : "클립보드에 텍스트가 없습니다. 머리글을 포함해 CSV 텍스트나 스프레드시트의 셀을 복사한 뒤 다시 시도하세요."
            return
        }
        do {
            csvImport = try CSVImport(text: text, context: modelContext)
        } catch {
            importError = error.localizedDescription
        }
    }

    /// 권한을 얻은 뒤에 켠다. 이미 거부했으면 시스템이 묻지 않으므로 안내를 보여 준다.
    private func setReminder(_ isOn: Bool) {
        guard isOn else {
            isReminderEnabled = false
            return
        }
        Task {
            let center = UNUserNotificationCenter.current()
            isReminderEnabled = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            isReminderDenied = !isReminderEnabled
        }
    }
}

/// iPhone과 iPad에서는 공유 시트를, 공유 시트에 저장 메뉴가 없는 Mac에서는 저장 창을 연다.
private struct CSVExportButton: View {
    let title: String
    var systemImage = "square.and.arrow.up"
    let file: CSVFile

#if os(macOS)
    @State private var isSaving = false
    @State private var isSaveFailed = false

    var body: some View {
        Button(title, systemImage: systemImage) {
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
        ShareLink(item: file, preview: SharePreview(file.name)) {
            Label(title, systemImage: systemImage)
        }
            // 목록 안의 ShareLink는 쓸 수 없을 때도 흐려지지 않는다.
            .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
    }
#endif
}

/// 클립보드에 복사하고 잠시 복사했다고 알린다.
private struct CSVCopyButton: View {
    let title: String
    let file: CSVFile

    @State private var isCopied = false

    var body: some View {
        Button(isCopied ? "복사했습니다" : title, systemImage: isCopied ? "checkmark" : "doc.on.doc") {
            Clipboard.text = file.text
            isCopied = true
        }
        .task(id: isCopied) {
            guard isCopied else { return }
            try? await Task.sleep(for: .seconds(2))
            isCopied = false
        }
    }
}

/// iPhone, iPad와 Mac의 시스템 클립보드.
private enum Clipboard {
    /// 파일 앱이나 Finder에서 복사한 CSV 파일처럼 문자열로 바로 읽히지 않는 내용도 텍스트로 읽는다.
    private static let textTypes: [UTType] = [.commaSeparatedText, .tabSeparatedText, .utf8PlainText, .plainText]

    @MainActor static var text: String? {
        get {
#if os(macOS)
            let board = NSPasteboard.general
            if let text = board.string(forType: .string) { return text }
            for type in textTypes {
                if let data = board.data(forType: NSPasteboard.PasteboardType(type.identifier)),
                   let text = String(data: data, encoding: .utf8) {
                    return text
                }
            }
            let urls = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]
            return urls?.first.flatMap { try? String(contentsOf: $0, encoding: .utf8) }
#else
            let board = UIPasteboard.general
            if let text = board.string { return text }
            for type in textTypes {
                if let data = board.data(forPasteboardType: type.identifier),
                   let text = String(data: data, encoding: .utf8) {
                    return text
                }
            }
            return nil
#endif
        }
        set {
#if os(macOS)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(newValue ?? "", forType: .string)
#else
            UIPasteboard.general.string = newValue
#endif
        }
    }

    /// 붙여넣기 허용을 묻지 않고 텍스트가 있는지만 확인한다. iPhone과 iPad에서 허용하지 않았을 때를 가려낸다.
    @MainActor static var hasText: Bool {
#if os(macOS)
        false
#else
        UIPasteboard.general.hasStrings
#endif
    }
}

extension Bundle {
    /// "1.0 (7)"처럼 버전과 빌드 번호를 함께 보여 준다.
    var versionText: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "-"
        return "\(version) (\(build))"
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
