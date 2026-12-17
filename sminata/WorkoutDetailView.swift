//

import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.today) private var today
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let log: WorkoutLog
    let onDelete: () -> Void

    @State private var isEnteringResult = false
    @State private var isSaveFailed = false
    @State private var isEditing = false
    @State private var isCopying = false
    @State private var isConfirmingDelete = false

    var body: some View {
        let progress = log.progress(on: today)
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                header(progress)
                if progress.isPending {
                    actions(progress)
                }
                tiles
                WorkoutTimeline(plan: log.plan, result: log.result, progress: progress)
            }
            .padding(Spacing.large)
        }
        .readableWidth()
        .swipesBack()
        .navigationTitle(log.exercise)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .toolbar {
            ToolbarItem {
                Button("삭제", systemImage: "trash", role: .destructive) {
                    isConfirmingDelete = true
                }
                .help("삭제")
                .confirmationDialog("이 일정을 삭제할까요?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                    Button("삭제", role: .destructive, action: onDelete)
                }
            }
            ToolbarItem {
                WorkoutExportMenu(logs: [log])
            }
            ToolbarItem {
                Button("복사해 새 일정 작성", systemImage: "plus.square.on.square") {
                    isCopying = true
                }
                .help("복사해 새 일정 작성")
            }
            ToolbarItem {
                Button("수정", systemImage: "pencil") {
                    isEditing = true
                }
                .help("수정")
            }
        }
        .sheet(isPresented: $isEditing) {
            WorkoutEditorView(log: log)
        }
        .sheet(isPresented: $isCopying) {
            WorkoutEditorView(copying: log)
        }
        .sheet(isPresented: $isEnteringResult) {
            WorkoutResultView(log: log)
        }
        .alert("저장하지 못했습니다", isPresented: $isSaveFailed) {}
    }

    private func update(_ change: (WorkoutLog) -> Void) {
        change(log)
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            isSaveFailed = true
        }
    }

    private func header(_ progress: WorkoutProgress) -> some View {
        // 글자가 아주 크면 배지가 종목명을 밀어내므로 아래에 둔다.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.medium))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.medium))
        return layout {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(log.exercise)
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                Text(log.date, format: .dateTime.year().month().day().weekday())
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            StatusBadge(progress: progress)
                .fixedSize()
        }
        .cardStyle()
    }

    private func actions(_ progress: WorkoutProgress) -> some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Button("결과 입력", systemImage: "square.and.pencil") {
                isEnteringResult = true
            }
            if progress == .missed {
                Button("오늘로 옮기기", systemImage: "calendar") {
                    update { $0.date = today }
                }
                Button("건너뛰기", systemImage: "forward") {
                    update { $0.status = .skipped }
                }
                Text("운동일이 지났지만 결과가 없습니다.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.bordered)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder
    private var tiles: some View {
        let values = [("부하", Weight.displayed(log.load)), ("횟수", log.reps), ("세트 수", log.sets), ("운동 방식", log.method)]
            .filter { !$0.1.isEmpty }
        if !values.isEmpty {
            TileLayout(spacing: Spacing.medium) {
                ForEach(values, id: \.0) { title, value in
                    VStack(alignment: .leading, spacing: Spacing.small) {
                        Text(title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(value)
                            .font(.title2.bold())
                            .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .cardStyle()
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

/// 같은 너비의 타일을 한 줄에 놓고, 내용이 들어가지 않으면 두 열이나 한 열로 바꾼다.
private struct TileLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let heights = rowHeights(width: width, subviews: subviews)
        return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(heights.count - 1))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns = columnCount(width: bounds.width, subviews: subviews)
        let width = columnWidth(columns, in: bounds.width)
        var y = bounds.minY
        for (row, height) in rowHeights(width: bounds.width, subviews: subviews).enumerated() {
            for (column, subview) in subviews.dropFirst(row * columns).prefix(columns).enumerated() {
                subview.place(
                    at: CGPoint(x: bounds.minX + CGFloat(column) * (width + spacing), y: y),
                    proposal: ProposedViewSize(width: width, height: height)
                )
            }
            y += height + spacing
        }
    }

    private func columnCount(width: CGFloat, subviews: Subviews) -> Int {
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        return [subviews.count, 2].first { $0 <= subviews.count && widest <= columnWidth($0, in: width) } ?? 1
    }

    private func columnWidth(_ columns: Int, in width: CGFloat) -> CGFloat {
        max(0, (width - spacing * CGFloat(columns - 1)) / CGFloat(columns))
    }

    private func rowHeights(width: CGFloat, subviews: Subviews) -> [CGFloat] {
        let columns = columnCount(width: width, subviews: subviews)
        let proposal = ProposedViewSize(width: columnWidth(columns, in: width), height: nil)
        return stride(from: 0, to: subviews.count, by: columns).map { start in
            subviews.dropFirst(start).prefix(columns).map { $0.sizeThatFits(proposal).height }.max() ?? 0
        }
    }
}

/// 계획에서 결과로 이어지는 흐름. 비어 있는 쪽은 보여 주지 않는다.
private struct WorkoutTimeline: View {
    let plan: String
    let result: String
    let progress: WorkoutProgress

    var body: some View {
        if !plan.isEmpty || !result.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.small) {
                if !plan.isEmpty {
                    entry("계획", plan, systemImage: "circle", color: .secondary, isConnected: !result.isEmpty)
                }
                if !result.isEmpty {
                    entry("결과 · \(progress.title)", result, systemImage: progress.systemImage, color: progress.color, isConnected: false)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }

    private func entry(_ title: String, _ text: String, systemImage: String, color: Color, isConnected: Bool) -> some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            VStack(spacing: Spacing.small) {
                // 아이콘마다 너비가 달라도 세로선과 글이 어긋나지 않게 한다.
                Image(systemName: "circle")
                    .hidden()
                    .overlay {
                        Image(systemName: systemImage)
                            .foregroundStyle(color)
                    }
                    .font(.subheadline.weight(.semibold))
                if isConnected {
                    HStack { Divider() }
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.body)
                    .textSelection(.enabled)
            }
            .padding(.bottom, isConnected ? Spacing.large : 0)
        }
        // 세로선이 글 높이만큼 늘어나게 한다.
        .fixedSize(horizontal: false, vertical: true)
    }
}
