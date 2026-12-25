import SwiftUI

/// Lets the computer play one side.
struct ComputerOption: View {
    let side: Int
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            // Not a Label: in a list that keeps a wide column for the symbol.
            HStack(spacing: 6) {
                Image(systemName: isOn ? "checkmark" : ComputerMark.symbol)
                Text("도깨비").lineLimit(1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        }
            .toggleStyle(.button)
            // With a border it can be pressed by itself in a list row.
            .buttonStyle(.bordered)
            .tint(isOn ? Color.accentColor : .secondary)
            .accessibilityLabel("\(side + 1)번을 컴퓨터 도깨비에게 맡기기")
            .accessibilityIdentifier("computer-\(side)")
    }
}

/// Marks a side the computer plays. Takes the font around it.
struct ComputerMark: View {
    /// The blue flame a dokkaebi is seen by at night.
    static let symbol = "flame.fill"

    var body: some View {
        Image(systemName: Self.symbol)
            .foregroundStyle(.ink.opacity(0.7))
            .accessibilityLabel("도깨비")
    }
}
