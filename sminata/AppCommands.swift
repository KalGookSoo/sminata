//

#if os(macOS)
import SwiftUI

extension FocusedValues {
    /// 앞에 있는 창이 입력을 받는지. 시트나 대화상자가 떠 있으면 거짓이다.
    @Entry var isWindowKey: Bool?
    /// 앞에 있는 창에서 고른 탭.
    @Entry var screen: Binding<ContentView.Screen>?
    /// 값을 넣으면 앞에 있는 창이 위젯과 같은 방법으로 화면을 연다.
    @Entry var requestedLink: Binding<WidgetLink?>?
    @Entry var goBack: DismissAction?
    @Entry var isEditingWorkout: Binding<Bool>?
    @Entry var isConfirmingWorkoutDelete: Binding<Bool>?
    @Entry var isSearchFocused: FocusState<Bool>.Binding?
}

/// Mac의 메뉴 막대와 단축키. 앞에 있는 화면에서 할 수 없는 일은 흐리게 보여 준다.
struct AppCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    @FocusedValue(\.isWindowKey) private var isWindowKey
    @FocusedValue(\.screen) private var screen
    @FocusedValue(\.requestedLink) private var requestedLink
    @FocusedValue(\.goBack) private var goBack
    @FocusedValue(\.isEditingWorkout) private var isEditingWorkout
    @FocusedValue(\.isConfirmingWorkoutDelete) private var isConfirmingWorkoutDelete
    @FocusedValue(\.isSearchFocused) private var isSearchFocused

    /// SwiftUI는 메뉴를 열 때만 항목을 새로 고치므로, 단축키를 찾기 전에도 지금 화면에 맞게 새로 고친다.
    static func refreshMenusBeforeShortcuts() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.modifierFlags.contains(.command) {
                for menu in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] {
                    menu.delegate?.menuNeedsUpdate?(menu)
                }
            }
            return event
        }
    }

    var body: some Commands {
        // 작성 중인 시트 뒤에서 화면이 바뀌어 입력이 사라지지 않게 한다.
        let isBlocked = isWindowKey == false
        CommandGroup(replacing: .newItem) {
            Button("새 일정") { requestedLink?.wrappedValue = .addWorkout }
                .keyboardShortcut("n")
                .disabled(isBlocked || requestedLink == nil)
            Button("새 1RM") { requestedLink?.wrappedValue = .addOneRepMax }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(isBlocked || requestedLink == nil)
            Divider()
            Button("새 윈도우") { openWindow(id: sminataApp.mainWindowID) }
                .keyboardShortcut("n", modifiers: [.command, .option])
        }
        CommandGroup(after: .textEditing) {
            Button("검색") { isSearchFocused?.wrappedValue = true }
                .keyboardShortcut("f")
                .disabled(isSearchFocused == nil)
        }
        CommandGroup(before: .toolbar) {
            ForEach(Array(ContentView.Screen.allCases.enumerated()), id: \.element) { index, item in
                Button(item.title) { screen?.wrappedValue = item }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
                    .disabled(isBlocked || screen == nil)
            }
            Divider()
        }
        CommandMenu("이동") {
            Button("뒤로") { goBack?() }
                .keyboardShortcut("[")
                .disabled(isBlocked || goBack == nil)
            Button("오늘") { requestedLink?.wrappedValue = .today }
                .keyboardShortcut("t")
                .disabled(isBlocked || requestedLink == nil)
        }
        CommandMenu("일정") {
            Button("수정") { isEditingWorkout?.wrappedValue = true }
                .keyboardShortcut("e")
                .disabled(isBlocked || isEditingWorkout == nil)
            Button("삭제") { isConfirmingWorkoutDelete?.wrappedValue = true }
                .keyboardShortcut(.delete)
                .disabled(isBlocked || isConfirmingWorkoutDelete == nil)
        }
    }
}
#endif
