import SwiftUI

/// Lets the computer play one side. A switch in a list row; elsewhere give it the button style.
struct ComputerOption: View {
    let side: Int
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) { Label("\(side + 1)편은 컴퓨터", systemImage: ComputerMark.symbol) }
            .accessibilityIdentifier("computer-\(side)")
    }
}

/// Marks a side the computer plays.
struct ComputerMark: View {
    static let symbol = "desktopcomputer"

    var body: some View {
        Image(systemName: Self.symbol)
            .font(.caption)
            .foregroundStyle(.secondary)
            .accessibilityLabel("컴퓨터")
    }
}
