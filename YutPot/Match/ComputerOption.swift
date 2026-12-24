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
                Text("컴퓨터").lineLimit(1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        }
            .toggleStyle(.button)
            // With a border it can be pressed by itself in a list row.
            .buttonStyle(.bordered)
            .tint(isOn ? Color.accentColor : .secondary)
            .accessibilityLabel("\(side + 1)번은 컴퓨터")
            .accessibilityIdentifier("computer-\(side)")
    }
}

/// Marks a side the computer plays. Takes the font around it.
struct ComputerMark: View {
    static let symbol = "desktopcomputer"

    var body: some View {
        Image(systemName: Self.symbol)
            .foregroundStyle(.ink.opacity(0.7))
            .accessibilityLabel("컴퓨터")
    }
}
