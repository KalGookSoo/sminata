//

import SwiftUI

extension View {
    /// 이동해서 들어온 화면에 붙여, Mac에서 두 손가락을 오른쪽으로 쓸거나 ⌘[를 누르면 이전 화면으로 돌아가게 한다.
    /// iPhone과 iPad는 시스템의 뒤로 가기 제스처를 그대로 쓴다.
    func swipesBack() -> some View {
#if os(macOS)
        modifier(SwipeBack())
#else
        self
#endif
    }
}

#if os(macOS)
private struct SwipeBack: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content.background {
            Button("뒤로") { dismiss() }
                .keyboardShortcut("[", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
            SwipeBackMonitor { dismiss() }
        }
    }
}

/// 스크롤 뷰가 먼저 이벤트를 받으므로, 화면이 떠 있는 동안 창의 스크롤 이벤트를 지켜보기만 하고 그대로 넘긴다.
private struct SwipeBackMonitor: NSViewRepresentable {
    let action: () -> Void

    func makeNSView(context: Context) -> MonitorView { MonitorView() }

    func updateNSView(_ view: MonitorView, context: Context) {
        view.action = action
    }

    final class MonitorView: NSView {
        /// 세로로 스크롤하다 조금 기운 움직임을 뒤로 가기로 보지 않도록 정한 최소 거리.
        private static let threshold: CGFloat = 80

        var action: () -> Void = {}
        private var monitor: Any?
        private var distance = CGSize.zero

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = window == nil ? nil : NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                self?.track(event)
                return event
            }
        }

        private func track(_ event: NSEvent) {
            // 시트가 떠 있으면 이벤트의 창이 다르므로 반응하지 않는다.
            guard event.window == window else { return }
            if event.phase == .began { distance = .zero }
            // '자연스러운 스크롤' 설정과 관계없이 손가락이 움직인 방향으로 센다.
            let direction: CGFloat = event.isDirectionInvertedFromDevice ? 1 : -1
            distance.width += event.phase.isEmpty ? 0 : event.scrollingDeltaX * direction
            distance.height += event.phase.isEmpty ? 0 : abs(event.scrollingDeltaY)
            guard event.phase == .ended else { return }
            if distance.width > Self.threshold, distance.width > distance.height * 2 { action() }
            distance = .zero
        }
    }
}
#endif
