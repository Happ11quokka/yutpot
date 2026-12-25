import SwiftUI

/// What VoiceOver says about things that happen by themselves, such as sticks coming to rest or
/// the computer's move: one at a time, in order. Without VoiceOver it does nothing.
final class Announcer {
    static let shared = Announcer()

    private var waiting: [String] = []
    private var current: String?
    private var timeLimit: Task<Void, Never>?

    private init() {
        Task { [weak self] in
            let finished = NotificationCenter.default.notifications(named: UIAccessibility.announcementDidFinishNotification)
                .map { $0.userInfo?[UIAccessibility.announcementWasSuccessfulUserInfoKey] as? Bool ?? false }
            for await wasSaid in finished {
                #if DEBUG
                self?.transcript.append(wasSaid ? "(said)" : "(cut off)")
                #endif
                self?.sayNext()
            }
        }
    }

    func say(_ text: String) {
        guard isListening, !text.isEmpty else { return }
        waiting.append(text)
        if current == nil { sayNext() }
    }

    /// Drops everything else, also what is being said now. For pages people turn at their own pace.
    func sayInstead(_ text: String) {
        guard isListening else { return }
        waiting = text.isEmpty ? [] : [text]
        sayNext()
    }

    /// Waits until everything has been said, so that the game does not run ahead of the voice.
    func finish() async throws {
        while current != nil { try await Task.sleep(for: .seconds(0.1)) }
    }

    private func sayNext() {
        timeLimit?.cancel()
        current = waiting.isEmpty ? nil : waiting.removeFirst()
        guard let current else { return }
        #if DEBUG
        transcript.append(current)
        #endif
        // What VoiceOver says about a button that was just pressed or went away must not cut off a result.
        UIAccessibility.post(notification: .announcement, argument: NSAttributedString(
            string: current, attributes: [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.high]))
        timeLimit = Task {
            // In case VoiceOver never says that it finished: slower than anybody listens to it.
            try? await Task.sleep(for: .seconds(UIAccessibility.isVoiceOverRunning ? 4 + 0.2 * Double(current.count) : 0.5))
            if !Task.isCancelled { sayNext() }
        }
    }

    #if DEBUG
    /// For tests: with `-transcript YES` everything that would be said is also written down.
    private(set) var transcript: [String] = [] { didSet { onTranscript?(transcript) } }
    var onTranscript: (([String]) -> Void)?
    static let keepsTranscript = UserDefaults.standard.bool(forKey: "transcript")
    private var isListening: Bool { UIAccessibility.isVoiceOverRunning || Self.keepsTranscript }
    #else
    private var isListening: Bool { UIAccessibility.isVoiceOverRunning }
    #endif
}

extension View {
    /// Has VoiceOver say `text` when it appears or changes. Nil and "" say nothing.
    /// - Parameter delay: long enough for words that change in several steps to settle.
    /// - Parameter replacing: whether it takes the place of what is still to be said.
    func announces(_ text: String?, after delay: Double = 0.35, replacing: Bool = false) -> some View {
        task(id: text) {
            guard let text, (try? await Task.sleep(for: .seconds(delay))) != nil else { return }
            if replacing { Announcer.shared.sayInstead(text) } else { Announcer.shared.say(text) }
        }
    }
}

/// Where VoiceOver goes when what it was on is gone or of no more use. Left alone it would
/// land on the button that leaves the match.
enum GameFocus: Hashable { case status, throwButton, piece, otherPiece(Int), confirm }

typealias GameFocusBinding = AccessibilityFocusState<GameFocus?>.Binding

extension View {
    @ViewBuilder func accessibilityFocused(_ focus: GameFocusBinding?, on part: GameFocus) -> some View {
        if let focus { accessibilityFocused(focus, equals: part) } else { self }
    }
}

/// Moves things on the screen. With Reduce Motion they are simply there.
func withMotion(_ animation: Animation = .default, _ change: () -> Void) {
    if UIAccessibility.isReduceMotionEnabled { change() } else { withAnimation(animation, change) }
}
