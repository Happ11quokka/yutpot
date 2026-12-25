import SwiftUI
import YutnoriRules

/// The end of a match. The painting leaves its lower third free for the words.
struct VictoryScreen: View {
    let winner: Animal
    let restart: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @AccessibilityFocusState private var isTitleFocused: Bool

    private var words: some View {
        VStack(spacing: 8) {
            Text("\(winner.name) 편이 이겼도다!")
                .font(.brush(.largeTitle))
                .foregroundStyle(.ink)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("status")
                .accessibilityFocused($isTitleFocused)
            Text("말이 모두 하늘길을 건넜어요").font(.title3)
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            Spacer()
            // Large words reach up into the painting, so they get paper of their own.
            if textSize.isAccessibilitySize {
                words.padding(.horizontal, 20).padding(.vertical, 8).onPaper()
            } else {
                PieceArt(animal: winner)
                    .frame(width: 88, height: 88)
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
                    .accessibilityHidden(true)
                words
            }
            ButtonRow {
                Button { dismiss() } label: { Text("판 거두기").frame(maxWidth: .infinity) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("leave")
                Button(action: restart) { Text("한 판 더").frame(maxWidth: .infinity) }
                    .prominentStyle()
                    .accessibilityIdentifier("restart")
            }
            .controlSize(.extraLarge)
            .padding(.top, 12)
        }
        .multilineTextAlignment(.center)
        .besideOthers()
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color.clear
                .overlay { Image(file: "victory-night.jpg").resizable().scaledToFill() }
                .clipped()
                .ignoresSafeArea()
                .accessibilityHidden(true)
        }
        .accessibilityAddTraits(.isModal)
        .task {
            // Once it has faded in: the button that was pressed is gone, and this is the news.
            try? await Task.sleep(for: .seconds(1))
            isTitleFocused = true
        }
    }
}
