import ThrowScene
import UIKit

/// What players hear and feel. The game says what happened; what that sounds like is decided here,
/// and where the sound comes out by `output`.
final class GameFeedback {
    enum Cue {
        case toss
        /// One knock from the simulation, played the moment it happens.
        case impact(Impact)
        case piecePlaced, capture, win
    }

    static let shared = GameFeedback()

    /// Swap it, also while playing, to send the sound another way.
    var output: any SoundOutput = EngineSoundOutput() {
        didSet {
            oldValue.stop()
            if isActive { start(ownsSession: ownsSession) }
        }
    }

    private var isActive = false
    private var ownsSession = true
    /// The victory tune and the background music would clash.
    private var isMusicPaused = false
    private var turn = 0
    private let thud = UIImpactFeedbackGenerator(style: .medium)
    private let clack = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let outcome = UINotificationFeedbackGenerator()

    /// Call when a game comes to the front, and again when what people throw with changes.
    /// - Parameter ownsSession: false while something else needs the audio session as it is, as
    ///   AirPods do that are being thrown.
    func start(ownsSession: Bool) {
        isActive = true
        self.ownsSession = ownsSession
        output.start(sounds: Sound.allCases, ownsSession: ownsSession)
        updateMusic()
    }

    func stop() {
        isActive = false
        output.stop()
    }

    /// Call after the music switch changed.
    func updateMusic() {
        // From AirPods lying on a pillow nobody would hear it.
        output.setMusic(playing: isActive && ownsSession && FeedbackSettings.music.isOn && !isMusicPaused)
    }

    func newMatch() {
        isMusicPaused = false
        updateMusic()
    }

    func play(_ cue: Cue) {
        switch cue {
        case .toss:
            sound(next(of: [.throw1, .throw2]), 0.7)
            // Wakes the Taptic Engine, so the first knock is felt on time.
            if FeedbackSettings.haptics.isOn { [thud, clack].forEach { $0.prepare() } }
        case .impact(let impact):
            let strength = impact.strength
            switch impact.kind {
            case .floor:
                sound(next(of: [.mat1, .mat2]), strength.squareRoot())
                // Birch on straw still rings a little when it lands hard.
                if strength > 0.3 { sound(next(of: [.clack1, .clack4, .clack2, .clack5]), 0.45 * strength) }
                if strength > 0.15 { feel(thud, strength) }
            case .object:
                sound(next(of: [.clack1, .clack5, .clack3, .clack4, .clack2]), strength.squareRoot())
                feel(clack, max(0.3, strength))
            }
        case .piecePlaced:
            sound(.clack4, 0.35)
            feel(clack, 0.4)
        case .capture:
            sound(.capture, 0.8)
            feel(heavy, 1)
        case .win:
            isMusicPaused = true
            updateMusic()
            sound(.win, 0.9)
            if FeedbackSettings.haptics.isOn { outcome.notificationOccurred(.success) }
        }
    }

    private func sound(_ sound: Sound, _ volume: Float) {
        if isActive, FeedbackSettings.sound.isOn { output.play(sound, volume: volume) }
    }

    private func feel(_ generator: UIImpactFeedbackGenerator, _ strength: Float) {
        if FeedbackSettings.haptics.isOn { generator.impactOccurred(intensity: CGFloat(strength)) }
    }

    /// Takes turns, so the same recording is not heard twice in a row.
    private func next(of sounds: [Sound]) -> Sound {
        turn += 1
        return sounds[turn % sounds.count]
    }
}

/// The switches on the settings screen. The names are what is stored, so they must stay.
enum FeedbackSettings: String, CaseIterable {
    case sound, music, haptics

    var isOn: Bool { UserDefaults.standard.object(forKey: rawValue) as? Bool ?? true }
}
