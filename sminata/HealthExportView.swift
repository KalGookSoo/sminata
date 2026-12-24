//

import SwiftUI
import SwiftData

/// 날짜와 시작 시각, 운동 시간을 정해 건강 앱으로 내보내는 화면.
struct HealthExportView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var logs: [WorkoutLog]

    private let onExported: () -> Void

    /// 운동일과 시작 시각.
    @State private var start: Date
    @State private var minutes = 60
    @State private var exporter = HealthExporter()
    @State private var isExporting = false
    @State private var isDone = false
    @State private var isDenied = false
    @State private var errorMessage: String?

    init(date: Date, onExported: @escaping () -> Void = {}) {
        self.onExported = onExported
        // 일지에는 시각이 없으므로 방금 한 시간 운동을 마친 것으로 채운다.
        let time = Calendar.current.dateComponents([.hour, .minute], from: .now.addingTimeInterval(-3600))
        let start = Calendar.current.date(bySettingHour: time.hour!, minute: time.minute!, second: 0, of: date)
        _start = State(initialValue: start ?? date)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("운동일", selection: $start, displayedComponents: .date)
                    LabeledContent("완료한 일정") {
                        Text("\(finishedCount)개").monospacedDigit()
                    }
                } header: {
                    Label("Apple 건강", systemImage: "heart.fill")
                } footer: {
                    Text("HealthKit을 사용해 그날 결과나 성공 여부를 입력한 일정을 묶어 Apple 건강 앱에 근력 강화 운동 한 건으로 저장합니다. 건강 데이터는 읽지 않습니다.")
                }
                Section {
                    DatePicker("시작 시각", selection: $start, displayedComponents: .hourAndMinute)
                    Stepper(value: $minutes, in: 5...600, step: 5) {
                        LabeledContent("운동 시간") {
                            Text("\(minutes)분").monospacedDigit()
                        }
                    }
                } footer: {
                    if isFuture {
                        Text("운동이 끝난 시각이 지금보다 늦습니다. 시작 시각이나 운동 시간을 바꾸세요.")
                    } else {
                        Text("이미 내보낸 날짜를 다시 내보내면 새로 만들지 않고 바꿉니다.")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Apple 건강으로 내보내기")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("내보내기", action: export)
                        .disabled(finishedCount == 0 || isFuture || isExporting)
                }
            }
            .alert("내보냈습니다", isPresented: $isDone) {
                Button("확인") {
                    onExported()
                    dismiss()
                }
            }
            .alert("건강 앱에 쓸 수 있는 권한이 없습니다", isPresented: $isDenied) {
            } message: {
                Text("설정 > 앱 > 건강 > 데이터 접근 및 기기에서 Sminata의 운동 쓰기를 허용하세요.")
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
    }

    private var finishedCount: Int {
        let day = start.storedDay()
        return logs.count { $0.storedDay == day && $0.progress().isDone }
    }

    private var isFuture: Bool {
        start.addingTimeInterval(Double(minutes) * 60) > .now
    }

    private func export() {
        isExporting = true
        Task {
            do {
                if try await exporter.requestAccess() {
                    try await exporter.export(start: start, duration: Double(minutes) * 60)
                    isDone = true
                } else {
                    isDenied = true
                }
            } catch {
                errorMessage = error.localizedDescription
            }
            isExporting = false
        }
    }
}
