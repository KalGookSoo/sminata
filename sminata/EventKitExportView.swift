//

import EventKit
import SwiftUI

/// 저장할 캘린더나 목록을 고르고 내보내는 화면.
struct EventKitExportView: View {
    private enum Access {
        case requesting
        case granted
        case denied
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private let logs: [WorkoutLog]
    private let onExported: () -> Void
    @State private var exporter: EventKitExporter
    /// 마지막으로 고른 캘린더나 목록. 다시 내보낼 때 항목이 기본 캘린더로 옮겨지지 않게 한다.
    @AppStorage private var savedCalendarID: String

    @State private var access = Access.requesting
    @State private var calendars: [EKCalendar] = []
    @State private var calendarID = ""
    @State private var isExporting = false
    @State private var result: EventKitExporter.Result?
    @State private var errorMessage: String?

    init(target: EventKitTarget, logs: [WorkoutLog], onExported: @escaping () -> Void) {
        self.logs = logs
        self.onExported = onExported
        _exporter = State(initialValue: EventKitExporter(target: target))
        _savedCalendarID = AppStorage(wrappedValue: "", "exportCalendar.\(target)")
    }

    private var target: EventKitTarget { exporter.target }

    var body: some View {
        NavigationStack {
            Group {
                switch access {
                case .requesting:
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .granted:
                    form
                case .denied:
                    denied
                }
            }
            .navigationTitle(target.exportTitle)
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("내보내기", action: export)
                        .disabled(access != .granted || calendarID.isEmpty || isExporting)
                }
            }
            .alert("내보냈습니다", isPresented: Binding { result != nil } set: { _ in }, presenting: result) { _ in
                Button("확인") {
                    onExported()
                    dismiss()
                }
            } message: { result in
                Text("새로 만듦 \(result.createdCount)개, 갱신 \(result.updatedCount)개")
            }
            .alert(
                "내보내지 못했습니다",
                isPresented: Binding { errorMessage != nil } set: { if !$0 { errorMessage = nil } },
                presenting: errorMessage
            ) { _ in
            } message: { message in
                Text(message)
            }
        }
        .task { await requestAccess() }
#if os(macOS)
        .frame(minWidth: SheetSize.width, minHeight: 300)
#endif
    }

    private var form: some View {
        Form {
            Section {
                Picker(target.calendarTitle, selection: $calendarID) {
                    ForEach(calendars, id: \.calendarIdentifier) { calendar in
                        Text(calendar.title).tag(calendar.calendarIdentifier)
                    }
                }
                LabeledContent("일정") {
                    Text("\(logs.count)개").monospacedDigit()
                }
            } footer: {
                Text("이미 내보낸 일정은 새로 만들지 않고 갱신합니다. 메모 끝의 Sminata ID를 지우면 같은 일정을 찾을 수 없습니다.")
            }
        }
        .formStyle(.grouped)
    }

    private var denied: some View {
        ContentUnavailableView {
            Label("\(target.title) 접근 권한이 없습니다", systemImage: target.systemImage)
        } description: {
#if os(macOS)
            Text("시스템 설정 > 개인정보 보호 및 보안 > \(target.title)에서 Sminata에 전체 접근을 허용하세요.")
#else
            Text("설정 > 개인정보 보호 및 보안 > \(target.title)에서 Sminata에 전체 접근을 허용하세요.")
#endif
        } actions: {
            Button("설정 열기") { openURL(target.settingsURL) }
        }
    }

    private func requestAccess() async {
        do {
            access = try await exporter.requestAccess() ? .granted : .denied
        } catch {
            access = .denied
        }
        guard access == .granted else { return }
        calendars = exporter.calendars
        calendarID = [savedCalendarID, exporter.defaultCalendar?.calendarIdentifier]
            .compactMap { $0 }
            .first { id in calendars.contains { $0.calendarIdentifier == id } }
            ?? calendars.first?.calendarIdentifier ?? ""
    }

    private func export() {
        isExporting = true
        Task {
            do {
                result = try await exporter.export(logs, toCalendar: calendarID)
                savedCalendarID = calendarID
            } catch {
                errorMessage = error.localizedDescription
            }
            isExporting = false
        }
    }
}

private extension EventKitTarget {
    var exportTitle: String {
        switch self {
        case .calendar: "캘린더로 내보내기"
        case .reminders: "미리 알림으로 내보내기"
        }
    }

    var calendarTitle: String {
        switch self {
        case .calendar: "캘린더"
        case .reminders: "목록"
        }
    }

    /// 접근 권한을 바꿀 수 있는 설정 화면.
    var settingsURL: URL {
#if os(macOS)
        switch self {
        case .calendar: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!
        case .reminders: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders")!
        }
#else
        URL(string: UIApplication.openSettingsURLString)!
#endif
    }
}
