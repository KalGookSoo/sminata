//

#if os(macOS)
import SwiftUI

/// Mac에서 시트 안의 메뉴에 둔 ShareLink는 공유 창을 시트 뒤의 창에 띄워 모든 항목이 눌리지 않는다.
/// 공유 창을 이 뷰에 붙여 시트 위에 띄운다. `items`를 채우면 열고 비운다.
struct SharingPicker: NSViewRepresentable {
    @Binding var items: [Any]?

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        guard let items else { return }
        DispatchQueue.main.async {
            self.items = nil
            NSSharingServicePicker(items: items).show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
        }
    }
}
#endif
