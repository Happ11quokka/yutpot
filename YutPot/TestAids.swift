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
                    for window in scene.windows { shorten(window, on: scene.screen) }
                }
            }
    }

    private func shorten(_ window: UIWindow, on screen: UIScreen) {
        window.frame = CGRect(x: (screen.bounds.width - 375) / 2, y: 90, width: 375, height: 667)
        Task {
            // Known only after a layout. The window keeps the insets of the simulator's own screen.
            try? await Task.sleep(for: .seconds(0.2))
            let insets = window.rootViewController?.view.safeAreaInsets ?? .zero
            NSLog("short screen: window %@ root %@ scene %@", "\(window.safeAreaInsets)", "\(insets)", "\(String(describing: window.windowScene?.statusBarManager?.statusBarFrame))")
            window.rootViewController?.additionalSafeAreaInsets = UIEdgeInsets(top: 20 - insets.top, left: 0, bottom: -insets.bottom, right: 0)
        }
    }
}
#endif
