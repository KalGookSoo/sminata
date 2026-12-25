//

import SwiftUI

/// 고른 일정을 이동하거나 복제할 날을 정하는 메뉴. 옮길 수 없는 일정이 있으면 메뉴에서 미리 알린다.
struct WorkoutTransferMenu: View {
    @Environment(\.today) private var today

    let transfer: WorkoutTransfer
    let logs: [WorkoutLog]
    let onSelect: (Date) -> Void
    /// 달력에서 날짜를 고르는 화면을 연다.
    let onChooseDate: () -> Void

    var body: some View {
        let doneCount = logs.count - transfer.sendable(logs).count
        Menu(transfer.title, systemImage: transfer.systemImage) {
            if doneCount > 0 {
                Section("결과를 적은 \(doneCount)개는 옮기지 않습니다") { days }
            } else {
                days
            }
        }
        .help(transfer.title)
    }

    @ViewBuilder
    private var days: some View {
        button("오늘", today)
        button("내일", Calendar.current.date(byAdding: .day, value: 1, to: today)!)
        Button("날짜 선택…", action: onChooseDate)
            .disabled(transfer.sendable(logs).isEmpty)
    }

    private func button(_ title: String, _ date: Date) -> some View {
        Button(title) { onSelect(date) }
            .disabled(transfer.targets(in: logs, to: date).isEmpty)
    }
}

/// 고른 일정을 이동하거나 복제할 날을 달력에서 고르는 화면.
struct WorkoutTransferView: View {
    @Environment(\.dismiss) private var dismiss

    let transfer: WorkoutTransfer
    let logs: [WorkoutLog]
    /// 날마다 이미 있는 일정을 보고 고르도록 캘린더에 표시할 전체 기록.
    let allLogs: [WorkoutLog]
    let records: [OneRepMax]
    let checkedCounts: [Date: Int]
    @State var date: Date
    let onConfirm: (Date) -> Void

    private var title: String { "일정 \(transfer.sendable(logs).count)개 \(transfer.title)" }

    private var picker: some View {
        VStack(spacing: 0) {
            WorkoutCalendarView(
                logs: allLogs, records: records, checkedCounts: checkedCounts, day: $date, isCollapsible: false
            )
            let doneCount = logs.count - transfer.sendable(logs).count
            if doneCount > 0 {
                Text("결과를 적은 \(doneCount)개는 옮기지 않습니다")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, Spacing.medium)
                    .padding([.horizontal, .bottom], Spacing.large)
            }
        }
    }

    private var cancelButton: some View {
        Button("취소", role: .cancel) { dismiss() }
            .keyboardShortcut(.cancelAction)
    }

    private var confirmButton: some View {
        Button {
            onConfirm(date)
            dismiss()
        } label: {
            Text("\(date.formatted(.dateTime.month().day().weekday()))로 \(transfer.title)")
                .monospacedDigit()
#if !os(macOS)
                .fontWeight(.semibold)
                .foregroundStyle(.onAccent)
                .frame(maxWidth: .infinity)
#endif
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .keyboardShortcut(.defaultAction)
        .disabled(transfer.targets(in: logs, to: date).isEmpty)
    }

#if os(macOS)
    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.headline)
                .monospacedDigit()
                .padding(Spacing.large)
            Divider()
            picker
            Divider()
            HStack(spacing: Spacing.medium) {
                Spacer()
                cancelButton.controlSize(.large)
                confirmButton
            }
            .padding(Spacing.large)
        }
        .frame(width: SheetSize.width)
    }
#else
    var body: some View {
        NavigationStack {
            ScrollView { picker }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { cancelButton }
                }
                .safeAreaBar(edge: .bottom) {
                    confirmButton
                        .padding(.horizontal, Spacing.large)
                        .padding(.bottom, Spacing.medium)
                }
        }
    }
#endif
}

/// 이동하거나 복제한 뒤 선택 막대가 있던 자리에 결과를 알리고 되돌리게 하는 막대.
struct WorkoutTransferNotice: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.today) private var today

    let result: WorkoutTransferResult
    let onUndo: () -> Void
    let onClose: () -> Void

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: Spacing.medium))
        layout {
            VStack(alignment: .leading, spacing: Spacing.small / 2) {
                Text(result.message(today: today))
                    .font(.subheadline.weight(.semibold))
                if let note = result.note {
                    Text(note).font(.caption)
                }
            }
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, Spacing.medium)
            HStack(spacing: Spacing.small) {
                Button("실행 취소", action: onUndo)
                    .buttonStyle(.capsule())
                Button("닫기", systemImage: "xmark", action: onClose)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.capsule())
                    .help("닫기")
            }
            .fixedSize()
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
    }
}
