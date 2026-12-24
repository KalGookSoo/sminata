//

import SwiftUI

/// 내보내거나 삭제하려고 고른 일정.
struct WorkoutChecking {
    private(set) var ids: Set<WorkoutLog.ID> = []
    /// 마지막으로 누른 일정. 범위를 고를 때 시작점으로 쓴다.
    private(set) var lastPressed: WorkoutLog.ID?
    private var idsBeforePress: Set<WorkoutLog.ID> = []

    func contains(_ log: WorkoutLog) -> Bool { ids.contains(log.id) }

    /// 누른 일정을 고르거나 해제한다. 앞서 고른 일정은 그대로 둔다.
    mutating func press(_ id: WorkoutLog.ID) {
        idsBeforePress = ids
        lastPressed = id
        ids.formSymmetricDifference([id])
    }

    /// 마지막으로 누른 일정부터 누른 일정까지 화면 순서대로 더한다. 시작점이 화면에 없으면 누른 일정만 더한다.
    mutating func extend(to id: WorkoutLog.ID, in order: [WorkoutLog.ID]) {
        idsBeforePress = ids
        let end = order.firstIndex(of: id)
        let start = order.firstIndex { $0 == lastPressed } ?? end
        lastPressed = id
        if let start, let end {
            ids.formUnion(order[min(start, end)...max(start, end)])
        }
    }

    /// 더블 클릭의 첫 클릭으로 바뀐 선택을 되돌린다.
    mutating func undoPress() {
        ids = idsBeforePress
    }

    /// 묶음을 모두 고른다. 이미 모두 골랐으면 해제한다.
    mutating func toggleAll(_ group: Set<WorkoutLog.ID>) {
        ids = ids.isSuperset(of: group) ? ids.subtracting(group) : ids.union(group)
    }

    mutating func remove(_ removed: some Sequence<WorkoutLog.ID>) {
        ids.subtract(removed)
    }

    mutating func clear() {
        ids = []
    }
}

extension WorkoutLog {
    static func dayCount(of logs: [WorkoutLog]) -> Int {
        Set(logs.map(\.storedDay)).count
    }

    /// 지난 날짜부터 이어 적은 운동일. 날짜가 많으면 나머지는 날 수만 적고, 올해가 아니면 연도도 적는다.
    static func daysText(of logs: [WorkoutLog], today: Date, limit: Int = 5) -> String {
        let days = Set(logs.map(\.date)).sorted()
        let text = days.prefix(limit)
            .map { day in
                let isThisYear = Calendar.current.isDate(day, equalTo: today, toGranularity: .year)
                let format = Date.FormatStyle.dateTime.month().day()
                return day.formatted(isThisYear ? format : format.year())
            }
            .joined(separator: ", ")
        return days.count > limit ? "\(text) 외 \(days.count - limit)일" : text
    }
}

/// 누르면 고르고, 상세 버튼으로 여는 일정.
struct CheckableWorkoutRow: View {
    /// 줄 전체를 누를 수 있게 목록의 안쪽 여백을 줄 안에 둔다. Mac의 목록은 여백을 없애도 양옆을 띄운다.
#if os(macOS)
    private static let inset: CGFloat = 0
#else
    private static let inset = Spacing.large
#endif

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isHovered = false

    let log: WorkoutLog
    /// 방향키로 옮겨 온 줄인지.
    let isFocused: Bool
    /// 이 줄이 있는 목록의 일정을 화면 순서대로 늘어놓은 것.
    let order: [WorkoutLog.ID]
    @Binding var checking: WorkoutChecking
    let onOpen: () -> Void

    var body: some View {
        let isChecked = checking.contains(log)
        // 글자가 아주 크면 상세 버튼이 종목명을 밀어내므로 아래에 둔다.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 0))
        layout {
            Button(action: press) {
                HStack(spacing: Spacing.medium) {
                    SelectionTile(name: log.exercise, isSelected: isChecked)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    WorkoutRow(log: log)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.leading, Self.inset)
                .padding(.trailing, Spacing.small)
                .padding(.vertical, Spacing.medium + Spacing.small)
                .contentShape(.rect)
            }
            .buttonStyle(RowPressStyle())
            .accessibilityAddTraits(isChecked ? .isSelected : [])
            Button(action: onOpen) {
                HStack(spacing: Spacing.small / 2) {
                    Text("상세")
                    Image(systemName: "chevron.forward").imageScale(.small)
                }
                .fixedSize()
            }
            .buttonStyle(.capsule())
            .padding(.trailing, Self.inset)
            .help("상세")
            .accessibilityLabel("\(log.exercise) 상세")
        }
        .onHover { isHovered = $0 }
        .listRowInsets(EdgeInsets())
        .listRowBackground(CheckableRowBackground(isChecked: isChecked, isHovered: isHovered, isFocused: isFocused))
    }

    private func press() {
#if os(macOS)
        if let event = NSApp.currentEvent, event.type == .leftMouseUp {
            if event.clickCount == 2, checking.lastPressed == log.id {
                checking.undoPress()
                onOpen()
                return
            }
            if event.modifierFlags.contains(.shift) {
                checking.extend(to: log.id, in: order)
                return
            }
        }
#endif
        checking.press(log.id)
    }
}

private struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.5 : 1)
    }
}

private struct CheckableRowBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isChecked: Bool
    let isHovered: Bool
    let isFocused: Bool

    var body: some View {
        ZStack {
#if !os(macOS)
            Color(.secondarySystemGroupedBackground)
#endif
            Rectangle().fill(.tint.opacity(isChecked ? TintedFill.row : isHovered ? TintedFill.hover : 0))
            if isFocused {
                RoundedRectangle(cornerRadius: Radius.small).strokeBorder(.tint, lineWidth: 2)
            }
        }
        .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: isChecked)
    }
}

/// 일정 묶음의 제목. 하나라도 고르면 묶음의 일정을 모두 고르거나 해제하는 버튼을 함께 보여 준다.
struct CheckableSectionHeader: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: String
    let logs: [WorkoutLog]
    let isChecking: Bool
    @Binding var checking: WorkoutChecking

    var body: some View {
        let ids = Set(logs.map(\.id))
        let isAllChecked = !ids.isEmpty && checking.ids.isSuperset(of: ids)
        let action = isAllChecked ? "모두 해제" : "모두 선택"
        let isShown = isChecking && !logs.isEmpty
        HStack {
            Text(title).monospacedDigit()
            Spacer()
            // 나타날 때 목록이 밀리지 않도록 자리는 늘 잡아 두고, 제목보다 높아지지 않게 한다.
            Button { checking.toggleAll(ids) } label: {
                // 글자가 아주 크면 날짜를 밀어내므로 기호만 둔다.
                if dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: isAllChecked ? "xmark" : "checkmark")
                } else {
                    Text(action)
                }
            }
                .buttonStyle(.capsule())
                .padding(.vertical, -Spacing.large)
                .opacity(isShown ? 1 : 0)
                .disabled(!isShown)
                .accessibilityHidden(!isShown)
                .accessibilityLabel("\(title) \(action)")
        }
    }
}

/// 고른 일정이 있을 때 화면 아래에 두는 막대.
struct CheckingBar<ExportButton: View>: View {
    @Environment(\.today) private var today
    @State private var isConfirmingDelete = false

    let logs: [WorkoutLog]
    let exportButton: ExportButton
    let onClear: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.medium) { items }
            HStack(spacing: Spacing.small) { items }
                .labelStyle(.iconOnly)
            VStack(spacing: 0) {
                count
                HStack(spacing: Spacing.medium) { buttons }
                    .labelStyle(.iconOnly)
            }
            .padding(.vertical, Spacing.medium)
        }
        .padding(.horizontal, Spacing.medium)
        .confirmationDialog(
            "\(WorkoutLog.dayCount(of: logs))일의 일정 \(logs.count)개를 삭제할까요?", isPresented: $isConfirmingDelete, titleVisibility: .visible
        ) {
            Button("삭제", role: .destructive, action: onDelete)
        } message: {
            Text(WorkoutLog.daysText(of: logs, today: today))
        }
    }

    @ViewBuilder
    private var items: some View {
        export
        Spacer(minLength: 0)
        count
        clearButton
        Spacer(minLength: 0)
        deleteButton
    }

    @ViewBuilder
    private var buttons: some View {
        export
        clearButton
        deleteButton
    }

    private var export: some View {
        exportButton
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(.capsule(.prominent))
            .fixedSize()
    }

    private var count: some View {
        Text("\(WorkoutLog.dayCount(of: logs))일 · \(logs.count)개 선택")
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .fixedSize()
    }

    private var clearButton: some View {
        Button("선택 해제", systemImage: "xmark", action: onClear)
            .buttonStyle(.capsule())
            .help("선택 해제")
            .fixedSize()
    }

    private var deleteButton: some View {
        Button("삭제", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
            .buttonStyle(.capsule(.destructive))
            .help("삭제")
            .fixedSize()
    }
}

#if os(macOS)
/// 방향키로 줄을 옮기고, 스페이스로 고르고, 리턴으로 상세를 연다.
private struct RowKeyboard: ViewModifier {
    @FocusState private var isFocused: Bool

    /// 상세가 열려 있으면 뒤에 있는 목록이 키를 받지 않게 한다.
    let isEnabled: Bool
    let order: [WorkoutLog.ID]
    @Binding var focusedRow: WorkoutLog.ID?
    @Binding var checking: WorkoutChecking
    let onOpen: (WorkoutLog.ID) -> Void

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .focusable(isEnabled)
                .focusEffectDisabled()
                .focused($isFocused)
                .onChange(of: isEnabled, initial: true) { isFocused = isEnabled }
                .onKeyPress(.downArrow) { move(by: 1, proxy) }
                .onKeyPress(.upArrow) { move(by: -1, proxy) }
                .onKeyPress(.space) { perform { checking.press($0) } }
                .onKeyPress(.return) { perform(onOpen) }
                // 마우스로 누르면 다음 방향키는 그 줄에서 시작한다.
                .onChange(of: checking.lastPressed) {
                    if checking.lastPressed != focusedRow { focusedRow = nil }
                    isFocused = true
                }
        }
    }

    private func move(by offset: Int, _ proxy: ScrollViewProxy) -> KeyPress.Result {
        guard isEnabled, !order.isEmpty else { return .ignored }
        let current = order.firstIndex { $0 == focusedRow ?? checking.lastPressed }
        let next = current.map { min(max($0 + offset, 0), order.count - 1) } ?? (offset > 0 ? 0 : order.count - 1)
        focusedRow = order[next]
        proxy.scrollTo(order[next])
        return .handled
    }

    private func perform(_ action: (WorkoutLog.ID) -> Void) -> KeyPress.Result {
        guard isEnabled, let focusedRow, order.contains(focusedRow) else { return .ignored }
        action(focusedRow)
        return .handled
    }
}
#endif

extension View {
    /// 일정 목록에 붙여 Mac에서 키보드로 고르고 열게 한다.
    func rowKeyboard(
        isEnabled: Bool,
        order: [WorkoutLog.ID],
        focusedRow: Binding<WorkoutLog.ID?>,
        checking: Binding<WorkoutChecking>,
        onOpen: @escaping (WorkoutLog.ID) -> Void
    ) -> some View {
#if os(macOS)
        modifier(RowKeyboard(
            isEnabled: isEnabled, order: order, focusedRow: focusedRow, checking: checking, onOpen: onOpen
        ))
#else
        self
#endif
    }
}
