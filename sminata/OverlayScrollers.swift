//

#if os(macOS)
import AppKit
import ObjectiveC

extension NSScroller {
    /// 시스템 설정의 '스크롤 막대 보기'나 마우스 연결과 관계없이 앱의 모든 스크롤 막대를 오버레이로 쓴다.
    /// 평소에는 숨었다가 스크롤할 때만 내용 위에 떠서, 막대 너비만큼 내용 폭이 줄었다 늘며 흔들리지 않는다.
    /// iOS의 스크롤 막대는 원래 오버레이라 따로 할 일이 없다.
    static func alwaysUseOverlayStyle() {
        guard
            let system = class_getClassMethod(NSScroller.self, #selector(getter: NSScroller.preferredScrollerStyle)),
            let overlay = class_getClassMethod(NSScroller.self, #selector(getter: NSScroller.overlayScrollerStyle))
        else { return }
        method_exchangeImplementations(system, overlay)
    }

    @objc private class var overlayScrollerStyle: NSScroller.Style { .overlay }
}
#endif
