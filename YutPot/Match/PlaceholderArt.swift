import SwiftUI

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

/// A side's piece. Sides differ in shape as well as colour.
struct PieceArt: View {
    let side: Int

    var body: some View {
        if side == 0 {
            Circle().fill(Color(red: 0.75, green: 0.18, blue: 0.15))
        } else {
            Rectangle().fill(Color(red: 0.13, green: 0.33, blue: 0.62)).padding(2)
        }
    }
}
