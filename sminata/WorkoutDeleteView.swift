//

import SwiftUI

/// 고른 일정을 지우기 전에 지울 일정을 목록처럼 모두 보여 주고 확인받는 화면.
struct WorkoutDeleteView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.today) private var today
#if os(macOS)
    @State private var listHeight: CGFloat = 0
#endif

    let logs: [WorkoutLog]
    let onConfirm: () -> Void

    var body: some View {
        content
            // 다른 기기에서 모두 삭제되어 지울 일정이 없으면 닫는다.
            .onChange(of: logs.isEmpty) { dismiss() }
    }

    private var title: String { "일정 \(logs.count)개 삭제" }

    private var cancelButton: some View {
        Button("취소", role: .cancel) { dismiss() }
            .keyboardShortcut(.cancelAction)
    }

    /// 리턴으로 지워지지 않도록 기본 버튼으로 두지 않는다.
    private var deleteButton: some View {
        Button(role: .destructive) {
            onConfirm()
            dismiss()
        } label: {
            Text("\(logs.count)개 삭제")
#if !os(macOS)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
#endif
        }
        .buttonStyle(.borderedProminent)
        .tint(.red)
        .controlSize(.large)
    }

    private func header(_ date: Date) -> some View {
        Text(date.dayTitle(today: today)).monospacedDigit()
    }

#if os(macOS)
    /// `List`는 내용의 높이를 알려 주지 않으므로, 일정이 적을 때 창을 줄일 수 있게 직접 쌓는다.
    private var content: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.headline)
                .monospacedDigit()
                .padding(Spacing.large)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.extraLarge) {
                    ForEach(WorkoutLog.groupedByDay(logs), id: \.date) { day in
                        VStack(alignment: .leading, spacing: Spacing.medium) {
                            header(day.date)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            ForEach(day.logs) { log in
                                Divider()
                                WorkoutRow(log: log)
                            }
                        }
                    }
                }
                .padding(Spacing.large)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
            }
            .frame(height: min(listHeight, SheetSize.height))
            Divider()
            HStack(spacing: Spacing.medium) {
                Spacer()
                cancelButton.controlSize(.large)
                deleteButton
            }
            .padding(Spacing.large)
        }
        .frame(width: SheetSize.width)
    }
#else
    private var content: some View {
        NavigationStack {
            List {
                ForEach(WorkoutLog.groupedByDay(logs), id: \.date) { day in
                    Section {
                        ForEach(day.logs) { WorkoutRow(log: $0) }
                    } header: {
                        header(day.date)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { cancelButton }
            }
            .safeAreaBar(edge: .bottom) {
                deleteButton
                    .padding(.horizontal, Spacing.large)
                    .padding(.bottom, Spacing.medium)
            }
        }
    }
#endif
}
