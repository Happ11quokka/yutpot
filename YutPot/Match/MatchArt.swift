import SwiftUI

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
    }
}

extension ShapeStyle where Self == Color {
    /// The colour of the brush.
    static var ink: Color { Color(red: 0.13, green: 0.10, blue: 0.08) }
    /// The green of painted temple beams: the one colour that belongs to no side, so it marks what can be pressed.
    static var beamGreen: Color { Color(red: 0.13, green: 0.40, blue: 0.29) }
}

extension View {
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
                .accessibilityHidden(true)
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

/// A side's piece. Sides differ in animal as well as colour.
struct PieceArt: View {
    private static let animals = ["piece-tiger.png", "piece-magpie.png", "piece-rabbit.png", "piece-turtle.png"]
    let side: Int

    var body: some View { Image(file: Self.animals[side]).resizable().interpolation(.high).scaledToFit() }
}
