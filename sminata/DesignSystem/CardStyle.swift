//

import SwiftUI

private struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Spacing.large)
            .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: Radius.large))
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
}
