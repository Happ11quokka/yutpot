import SwiftUI
import YutnoriRules

// PLACEHOLDER (ticket 06): single-colour basic shapes until the generated pictures exist.
// Replace the bodies here; sizes and places are set by whoever uses them.

/// The board's paper.
struct PaperArt: View {
    var body: some View { Rectangle().fill(Color(red: 0.95, green: 0.92, blue: 0.84)) }
}

/// The ring of one station.
struct StationArt: View {
    let isLarge: Bool

    var body: some View { Circle().fill(Color(red: 0.55, green: 0.50, blue: 0.44)).opacity(isLarge ? 1 : 0.6) }
}

/// One line between corners, drawn lying flat.
struct InkLineArt: View {
    var body: some View { Rectangle().fill(Color(red: 0.55, green: 0.50, blue: 0.44)).opacity(0.5) }
}

/// The piece of an animal. Animals differ in shape as well as colour.
struct PieceArt: View {
    let animal: Animal

    var body: some View {
        switch animal {
        case .tiger: Circle().fill(Color(red: 0.75, green: 0.18, blue: 0.15))
        case .magpie: Rectangle().fill(Color(red: 0.13, green: 0.33, blue: 0.62)).padding(2)
        case .rabbit: Capsule().fill(Color(red: 0.93, green: 0.68, blue: 0.10)).aspectRatio(0.62, contentMode: .fit)
        case .turtle: Rectangle().fill(Color(red: 0.12, green: 0.12, blue: 0.12)).aspectRatio(1, contentMode: .fit).rotationEffect(.degrees(45)).scaleEffect(0.76)
        }
    }

    /// For a number on top of the picture.
    static func inkColor(on animal: Animal) -> Color { animal == .rabbit ? .black : .white }
}
