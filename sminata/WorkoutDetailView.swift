//

import SwiftUI
import SwiftData

struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.today) private var today
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let log: WorkoutLog
    let onDelete: () -> Void

    @Query(sort: WorkoutLog.listOrder)
    private var logs: [WorkoutLog]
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
                volume
                WorkoutTimeline(plan: log.plan, result: log.result, progress: progress) {
                    isEnteringResult = true
                } moveToToday: {
                    update { $0.date = today }
                }
                previousPerformances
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
#if os(macOS)
        .focusedSceneValue(\.isEditingWorkout, $isEditing)
        .focusedSceneValue(\.isConfirmingWorkoutDelete, $isConfirmingDelete)
#endif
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
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.medium) { subtitle }
                    VStack(alignment: .leading, spacing: Spacing.small) { subtitle }
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            StatusBadge(progress: progress)
                .fixedSize()
        }
        .cardStyle()
    }

    @ViewBuilder
    private var subtitle: some View {
        if !log.method.isEmpty {
            Text(log.method)
                .chipStyle()
        }
        Text(log.date, format: .dateTime.year().month().day().weekday())
            .font(.subheadline)
            .monospacedDigit()
    }

    /// 부하, 횟수, 세트 수를 곱셈식처럼 잇는다. 입력한 글을 그대로 보여 주고 계산하지 않는다.
    @ViewBuilder
    private var volume: some View {
        let factors = [("부하", Weight.displayed(log.load)), ("회", log.reps), ("세트", log.sets)]
            .filter { !$0.1.isEmpty }
        if !factors.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text("볼륨")
                    .font(.caption)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.large) { volumeFactors(factors) }
                    VStack(alignment: .leading, spacing: Spacing.medium) { volumeFactors(factors) }
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
            .accessibilityElement(children: .combine)
        }
    }

    /// 같은 종목을 지난번에 얼마나 했는지.
    @ViewBuilder
    private var previousPerformances: some View {
        let previous = log.previousPerformances(in: logs)
        if !previous.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                Text("지난 기록")
                    .font(.subheadline.bold())
                    .accessibilityAddTraits(.isHeader)
                ForEach(previous) { log in
                    Divider()
                    PreviousPerformanceRow(log: log)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }

    private func volumeFactors(_ factors: [(title: String, value: String)]) -> some View {
        ForEach(factors, id: \.title) { title, value in
            HStack(alignment: .firstTextBaseline, spacing: Spacing.large) {
                if title != factors[0].title {
                    Text(verbatim: "×")
                        .font(.title)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(value)
                        .font(.title.bold())
                        .monospacedDigit()
                    Text(title)
                        .font(.caption)
                }
            }
        }
    }
}

private struct PreviousPerformanceRow: View {
    @Environment(\.today) private var today
    let log: WorkoutLog

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    date
                    Spacer()
                    badge
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    date
                    badge
                }
            }
            WorkoutSummary(load: log.load, reps: log.reps, sets: log.sets, method: log.method)
            if !log.result.isEmpty {
                Text(log.result.showingCardTitles)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var date: some View {
        Text("\(log.date.formatted(.dateTime.year().month().day())) · \(log.storedDay.relativeDay(to: today))")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .monospacedDigit()
    }

    private var badge: some View {
        StatusBadge(progress: log.progress(on: today)).fixedSize()
    }
}

/// 계획에서 결과로 이어지는 두 단계. 아직 결과가 없으면 결과 자리에서 바로 입력한다.
private struct WorkoutTimeline: View {
    let plan: String
    let result: String
    let progress: WorkoutProgress
    let enterResult: () -> Void
    let moveToToday: () -> Void

    var body: some View {
        if !plan.isEmpty || !result.isEmpty || progress.isPending {
            VStack(alignment: .leading, spacing: 0) {
                if !plan.isEmpty {
                    step("계획", isConnected: true) {
                        node { Text(verbatim: "1") }
                            .foregroundStyle(.background)
                            .background(.primary, in: Circle())
                    } content: {
                        bubble(plan, .fill.tertiary)
                    }
                }
                if progress.isPending {
                    step("결과", isConnected: false) {
                        node { Text(verbatim: plan.isEmpty ? "1" : "2") }
                            .foregroundStyle(.secondary)
                            .overlay { Circle().strokeBorder(.secondary, style: .pending) }
                    } content: {
                        resultPlaceholder
                    }
                } else {
                    step("결과 · \(progress.title)", isConnected: false) {
                        node { Image(systemName: progress.systemImage) }
                            .foregroundStyle(.background)
                            .background(progress.color, in: Circle())
                    } content: {
                        if !result.isEmpty {
                            bubble(result, progress.color.quinary)
                        }
                    }
                }
            }
            .cardStyle()
        }
    }

    private func step(
        _ title: String, isConnected: Bool, @ViewBuilder node: () -> some View, @ViewBuilder content: () -> some View
    ) -> some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            VStack(spacing: 0) {
                node()
                if isConnected {
                    Rectangle()
                        .fill(connector)
                        .frame(width: Spacing.small)
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                // 원과 같은 글자 크기와 여백을 써서 높이를 맞춘다.
                Text(title)
                    .font(.subheadline.bold())
                    .padding(.vertical, Spacing.medium)
                content()
            }
            .padding(.bottom, isConnected ? Spacing.large : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // 연결선이 글 높이만큼 늘어나게 한다.
        .fixedSize(horizontal: false, vertical: true)
    }

    private var connector: AnyShapeStyle {
        progress.isPending
            ? AnyShapeStyle(.fill)
            : AnyShapeStyle(LinearGradient(colors: [.primary, progress.color], startPoint: .top, endPoint: .bottom))
    }

    /// 숫자와 아이콘의 너비가 달라도 원의 크기가 같게 한다.
    private func node(@ViewBuilder content: () -> some View) -> some View {
        Text(verbatim: "00")
            .hidden()
            .overlay { content().fixedSize() }
            .font(.subheadline.bold())
            .monospacedDigit()
            .fixedSize()
            .padding(Spacing.medium)
    }

    /// 링크 줄은 그 자리에 카드로 보여 주고, 글 사이에 섞인 주소의 카드는 그 글 바로 뒤에 붙인다.
    private func bubble(_ text: String, _ background: some ShapeStyle) -> some View {
        let document = NoteDocument(text)
        return VStack(alignment: .leading, spacing: Spacing.medium) {
            ForEach(Array(document.passages.enumerated()), id: \.offset) { index, passage in
                if index > 0 {
                    let card = document.cards[index - 1]
                    LinkCard(title: card.title, url: card.url)
                }
                if document.cards.isEmpty || !passage.text.allSatisfy(\.isWhitespace) {
                    Text(passage.text.linkingWebAddresses)
                        .font(.body)
                        .textSelection(.enabled)
                    ForEach(passage.text.uniqueWebURLs, id: \.self) { LinkCard(url: $0) }
                }
            }
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: Radius.medium))
    }

    private var resultPlaceholder: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if progress == .missed {
                guide("운동일이 지났지만 결과가 없습니다.")
            }
            Button("결과 입력", systemImage: "square.and.pencil", action: enterResult)
                .buttonStyle(.borderedProminent)
#if os(iOS)
                .foregroundStyle(.onAccent)
#endif
            if progress == .missed {
                Button("오늘로 옮기기", systemImage: "calendar", action: moveToToday)
                    .buttonStyle(.bordered)
            }
            guide("수행한 뒤 성공 여부와 결과를 적어 주세요")
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.medium).strokeBorder(.secondary, style: .pending)
        }
    }

    private func guide(_ text: String) -> some View {
        Text(text)
            .font(.caption)
    }
}
