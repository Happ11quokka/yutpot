import SwiftUI

extension View {
    /// For words that stay on the screen beside something else, such as the table or a page that
    /// scrolls: twice the usual size at most, so that they do not hide it.
    func besideOthers() -> some View { dynamicTypeSize(...DynamicTypeSize.accessibility2) }
}

/// Side by side, or below each other when the words are too large for that.
struct ButtonRow<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        layout { content }
    }
}

/// Offers its content no more than this height. The content is as tall as it wants to be within that.
struct AtMost: Layout {
    let height: CGFloat

    private func limit(_ proposal: ProposedViewSize) -> ProposedViewSize { ProposedViewSize(width: proposal.width, height: min(height, proposal.height ?? height)) }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { subviews[0].sizeThatFits(limit(proposal)) }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: limit(proposal))
    }
}
