import SwiftUI
import YutnoriRules

extension Image {
    /// A picture from `Assets/Images`, by its file name.
    init(file: String) { self.init(uiImage: UIImage(named: file)!) }
}

// The pictures from `Assets/Images`, in the parts the screens put together.
// Sizes and places are set by whoever uses them.

/// A sheet of hanji of any size. Only the middle stretches; the torn edges keep their shape.
struct PaperArt: View {
    private static let sheet: UIImage = {
        let picture = UIImage(named: "hanji.png")!
        return UIImage(cgImage: picture.cgImage!, scale: 3, orientation: .up)
    }()

    var body: some View {
        Image(uiImage: Self.sheet).resizable(capInsets: EdgeInsets(top: 26, leading: 26, bottom: 26, trailing: 26), resizingMode: .stretch)
            .accessibilityHidden(true)
    }
}

extension ShapeStyle where Self == Color {
    /// The colour of the brush.
    static var ink: Color { Color(red: 0.13, green: 0.10, blue: 0.08) }
}

extension View {
    /// The button to press next. Its green carries white words in dark mode too, where the accent colour is too light for that.
    func prominentStyle() -> some View { buttonStyle(.borderedProminent).tint(Color("ProminentFill")) }

    /// Puts a view on a loose sheet of hanji. The paper is the same by day and by night, so
    /// everything on it uses light mode's colours.
    func onPaper(bleeding edges: Edge.Set = []) -> some View {
        background {
            PaperArt()
                // The torn edge is outside, so that nothing is written on it.
                .padding(-12)
                .padding(edges, -16)
                .shadow(color: .black.opacity(0.45), radius: 6, y: 3)
                .ignoresSafeArea(edges: edges.contains(.bottom) ? .bottom : [])
        }
        .environment(\.colorScheme, .light)
    }
}

/// The ring of one station.
struct StationArt: View {
    let isLarge: Bool

    var body: some View { Image(file: isLarge ? "ring-large.png" : "ring-small.png").resizable().scaledToFit() }
}

/// One brush stroke between two stations, drawn lying flat.
struct InkLineArt: View {
    var body: some View { Image(file: "ink-line.png").resizable() }
}

/// The piece of an animal: a wooden disc, each with its own animal and colour.
struct PieceArt: View {
    let animal: Animal

    var body: some View { Image(file: "piece-\(animal.rawValue).png").resizable().interpolation(.high).scaledToFit() }
}
