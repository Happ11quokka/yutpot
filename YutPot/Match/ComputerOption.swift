import SwiftUI

/// Lets the computer play one side.
struct ComputerOption: View {
    let side: Int
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) { Label("컴퓨터", systemImage: isOn ? "checkmark" : ComputerMark.symbol).lineLimit(1) }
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
