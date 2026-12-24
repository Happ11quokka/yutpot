import SwiftUI
import YutnoriRules

/// The fortune with its buttons, right after the throws or from the past ones.
struct FortuneResult: View {
    let fortune: YutFortune
    /// Nil for a past fortune.
    var again: (() -> Void)?
    @State private var image: FortuneImage?
    @AccessibilityFocusState private var isCardFocused: Bool

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                FortuneCard(fortune: fortune).frame(minHeight: geometry.size.height)
                    .accessibilityElement(children: .contain)
                    .accessibilityFocused($isCardFocused)
            }
        }
        .background { FortunePaper().ignoresSafeArea() }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ButtonRow {
                if let again {
                    Button(action: again) { Text(FortuneText.again).frame(maxWidth: .infinity) }
                        .buttonStyle(.bordered)
                        .accessibilityIdentifier("again")
                }
                if let image, let picture = UIImage(data: image.jpeg) {
                    ShareLink(item: image, preview: SharePreview(FortuneText.line(fortune), image: Image(uiImage: picture))) {
                        Label { Text(FortuneText.share) } icon: { Image(systemName: "square.and.arrow.up") }
                            .frame(maxWidth: .infinity)
                    }
                    .prominentStyle()
                    .accessibilityIdentifier("share")
                }
            }
            .controlSize(.extraLarge)
            .besideOthers()
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(.regularMaterial, ignoresSafeAreaEdges: .bottom)
        }
        // The paper is light, whatever the iPhone is set to.
        .environment(\.colorScheme, .light)
        .toolbarColorScheme(.light, for: .navigationBar)
        .onAppear { if image == nil { image = FortuneImage(fortune) } }
        .task {
            try? await Task.sleep(for: .seconds(0.6))
            isCardFocused = true
        }
    }
}
