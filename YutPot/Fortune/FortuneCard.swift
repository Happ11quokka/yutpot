import SwiftUI
import UniformTypeIdentifiers
import YutnoriRules

/// One fortune on the painted paper: on the screen, and in the shared picture.
struct FortuneCard: View {
    let fortune: YutFortune

    static let ink = Color(red: 0.17, green: 0.11, blue: 0.07)

    /// The old text is Chinese characters read the Korean way, also by VoiceOver in other languages.
    private static func spokenInKorean(_ hanja: String) -> AttributedString {
        AttributedString(hanja, attributes: AttributeContainer().languageIdentifier("ko-KR"))
    }

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.aspectRatio(FortuneArt.width / FortuneArt.top, contentMode: .fit)
            Spacer(minLength: 0)
            VStack(spacing: 8) {
                Text("\(FortuneText.appName) \(Text(FortuneText.title)) · \(Text(FortuneText.forFun))" as LocalizedStringKey)
                    .font(.footnote)
                    .accessibilityIdentifier("for fun")
                FortuneText.tosses(fortune)
                    .font(.headline)
                    .foregroundStyle(Color(red: 0.55, green: 0.13, blue: 0.10))
                    .accessibilityIdentifier("tosses")
                VStack(spacing: 2) {
                    Text(FortuneText.line(fortune)).font(.title2.bold()).accessibilityIdentifier("line")
                    Text(Self.spokenInKorean(fortune.hanja)).font(.body).tracking(4).accessibilityIdentifier("hanja")
                }
                Text(FortuneText.reading(fortune)).font(.callout).lineSpacing(3).accessibilityIdentifier("reading")
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(Self.ink)
            .padding(.horizontal, 28)
            Spacer(minLength: 0)
            Color.clear.aspectRatio(FortuneArt.width / FortuneArt.bottom, contentMode: .fit)
        }
        .background { FortuneArt() }
    }
}

/// The picture at any height: only the empty paper in its middle stretches.
private struct FortuneArt: View {
    static let width: CGFloat = 1440, top: CGFloat = 1015, bottom: CGFloat = 625

    var body: some View {
        GeometryReader { geometry in
            let scale = geometry.size.width / Self.width
            Image("fortune")
                .resizable(capInsets: EdgeInsets(top: Self.top, leading: 0, bottom: Self.bottom, trailing: 0))
                .frame(width: Self.width, height: geometry.size.height / scale)
                .scaleEffect(scale, anchor: .topLeading)
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Only the empty paper, to go on behind the bars.
struct FortunePaper: View {
    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height / 0.35
            Image("fortune").resizable()
                .frame(width: geometry.size.width, height: height)
                .offset(y: -height * 0.4)
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// The picture that is shared: the art and the fortune, no name, date or place.
nonisolated struct FortuneImage: Transferable {
    let jpeg: Data

    @MainActor init?(_ fortune: YutFortune) {
        // The same text size for everyone, whatever they read with.
        let card = FortuneCard(fortune: fortune).frame(width: 360, height: 640)
            .environment(\.dynamicTypeSize, .large).environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        renderer.isOpaque = true
        guard let jpeg = renderer.uiImage?.jpegData(compressionQuality: 0.9) else { return nil }
        self.jpeg = jpeg
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .jpeg) { $0.jpeg }.suggestedFileName("yut-fortune.jpg")
    }
}
