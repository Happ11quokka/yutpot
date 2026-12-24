#if DEBUG
import SwiftUI

/// For tests on one simulator.
///
/// `-shortScreen YES` gives the app the shortest screen it supports, that of an iPhone SE: a
/// window of 375 by 667 points with a status bar of 20 and no room lost at the bottom.
/// `-transcript YES` writes down what VoiceOver would say by itself.
struct TestAids: ViewModifier {
    @State private var transcript: [String] = []

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topLeading) {
                if Announcer.keepsTranscript {
                    Text(verbatim: transcript.joined(separator: "\n"))
                        .font(.system(size: 1)).foregroundStyle(.clear).allowsHitTesting(false)
                        .accessibilityIdentifier("transcript")
                }
            }
            .onAppear {
                Announcer.shared.onTranscript = { transcript = $0 }
                guard UserDefaults.standard.bool(forKey: "shortScreen") else { return }
                for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                    for window in scene.windows {
                        window.frame = CGRect(x: (scene.screen.bounds.width - 375) / 2, y: 90, width: 375, height: 667)
                        window.rootViewController?.additionalSafeAreaInsets.top = 20
                    }
                }
            }
    }
}
#endif
