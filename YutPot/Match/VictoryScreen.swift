import SwiftUI

/// The end of a match. The painting leaves its lower third free for the words.
struct VictoryScreen: View {
    let winner: Int
    let restart: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Spacer()
            PieceArt(side: winner)
                .frame(width: 88, height: 88)
                .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
                .accessibilityHidden(true)
            Text("\(winner + 1)편 승리!")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("status")
            Text("말이 모두 났어요").font(.title3)
            Button(action: restart) { Text("다시 하기").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)
                .padding(.top, 12)
                .accessibilityIdentifier("restart")
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color.clear
                .overlay { Image(file: "victory.jpg").resizable().scaledToFill() }
                .clipped()
                .ignoresSafeArea()
                .accessibilityHidden(true)
        }
        .environment(\.colorScheme, .light)
    }
}
