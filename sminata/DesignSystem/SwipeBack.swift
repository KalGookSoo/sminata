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
    /// 쓸어넘기는 동안 화면이 손가락을 따라 움직이는 최대 거리.
    private static let contentOffset: CGFloat = 32
    private static let indicatorSize: CGFloat = 44

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 뒤로 가기까지 쓸어넘긴 정도. 1이면 손가락을 뗄 때 돌아간다.
    @State private var progress: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(x: reduceMotion ? 0 : Self.contentOffset * progress)
            .background {
                Button("뒤로") { dismiss() }
                    .keyboardShortcut("[", modifiers: .command)
                    .opacity(0)
                    .accessibilityHidden(true)
                SwipeBackMonitor(progress: $progress) { dismiss() }
            }
            .overlay(alignment: .leading) { indicator }
    }

    /// 왼쪽 가장자리에서 밀려 들어와, 손가락을 떼면 돌아가는 지점에서 색이 채워지는 표시.
    private var indicator: some View {
        let isReady = progress >= 1
        return Image(systemName: "chevron.backward")
            .font(.title2.weight(.semibold))
            .foregroundStyle(isReady ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
            .frame(width: Self.indicatorSize, height: Self.indicatorSize)
            .background(isReady ? AnyShapeStyle(.tint) : AnyShapeStyle(.regularMaterial), in: Circle())
            .scaleEffect(isReady && !reduceMotion ? 1.15 : 1)
            .animation(.snappy(duration: 0.2), value: isReady)
            .offset(x: reduceMotion ? Spacing.large : (Self.indicatorSize + Spacing.large) * progress - Self.indicatorSize)
            // 조금만 쓸어도 알아볼 수 있게 절반에서 이미 또렷해진다.
            .opacity(min(progress * 2, 1))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// 스크롤 뷰가 먼저 이벤트를 받으므로, 화면이 떠 있는 동안 창의 스크롤 이벤트를 지켜보기만 하고 그대로 넘긴다.
private struct SwipeBackMonitor: NSViewRepresentable {
    @Binding var progress: CGFloat
    let action: () -> Void

    func makeNSView(context: Context) -> MonitorView { MonitorView() }

    func updateNSView(_ view: MonitorView, context: Context) {
        view.onChange = { progress = $0 }
        view.onEnd = { isReady in
            withAnimation(.spring) { progress = 0 }
            if isReady { action() }
        }
    }

    final class MonitorView: NSView {
        /// 세로로 스크롤하다 조금 기운 움직임을 뒤로 가기로 보지 않도록 정한 최소 거리.
        private static let threshold: CGFloat = 80

        var onChange: (CGFloat) -> Void = { _ in }
        var onEnd: (_ isReady: Bool) -> Void = { _ in }
        private var monitor: Any?
        private var distance = CGSize.zero
        private var progress: CGFloat = 0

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
            // 손가락을 뗀 뒤 관성으로 이어지는 이벤트는 단계가 비어 있다.
            guard event.window == window, !event.phase.isEmpty else { return }
            if event.phase == .began { distance = .zero }
            // '자연스러운 스크롤' 설정과 관계없이 손가락이 움직인 방향으로 센다.
            let direction: CGFloat = event.isDirectionInvertedFromDevice ? 1 : -1
            distance.width += event.scrollingDeltaX * direction
            distance.height += abs(event.scrollingDeltaY)

            let isHorizontal = distance.width > distance.height * 2
            let newProgress = isHorizontal ? min(distance.width / Self.threshold, 1) : 0
            if newProgress != progress {
                if newProgress == 1 {
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                }
                progress = newProgress
                onChange(newProgress)
            }

            guard event.phase == .ended || event.phase == .cancelled else { return }
            if progress > 0 { onEnd(event.phase == .ended && progress == 1) }
            distance = .zero
            progress = 0
        }
    }
}
#endif
