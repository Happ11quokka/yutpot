import ThrowScene
import UIKit

/// What players hear and feel. The game says what happened; what that sounds like is decided here,
/// and where it comes out by a `SoundOutput`: one for playing with the iPhone, one while AirPods are thrown.
final class GameFeedback {
    enum Cue {
        case toss
        /// One knock from the simulation, played the moment it happens.
        case impact(Impact, of: Material)
        /// Everything thrown lies still and the result can be read.
        case settled
        case piecePlaced, capture, win
        /// A paper puppet in the library was touched.
        case puppet(Sound?)
    }

    /// What is thrown, for the sound of it.
    enum Material { case yut, die, juryeonggu }

    static let shared = GameFeedback()

    private let iPhoneOutput: any SoundOutput
    private let airPodsOutput: any SoundOutput
    private lazy var output: any SoundOutput = iPhoneOutput
    private(set) var isActive = false
    /// Whoever turned it on last. A screen that closes late must not silence the next one.
    private weak var owner: AnyObject?
    /// The victory tune and the background music would clash.
    private var isMusicPaused = false
    /// While a book is open: there the sounds themselves are to be heard.
    var isMusicMuted = false { didSet { updateMusic() } }
    private var turns: [[Sound]: Int] = [:]
    private let thud = UIImpactFeedbackGenerator(style: .medium)
    private let clack = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let outcome = UINotificationFeedbackGenerator()

    init(iPhone: any SoundOutput = EngineSoundOutput(ownsSession: true), airPods: any SoundOutput = EffectPlayer()) {
        (iPhoneOutput, airPodsOutput) = (iPhone, airPods)
    }

    /// Call when a game comes to the front, and again when the AirPods are taken hold of or let go.
    func start(holdingAirPods: Bool, for owner: AnyObject? = nil) {
        self.owner = owner
        let next: any SoundOutput = holdingAirPods ? airPodsOutput : iPhoneOutput
        // The audio session goes straight to whoever needs it next, so nobody closes it in between.
        if next !== output { output.stop(closingSession: false) }
        output = next
        isActive = true
        output.start(sounds: Sound.allCases)
        updateMusic()
    }

    /// - Parameter owner: nil stops it whoever turned it on.
    func stop(for owner: AnyObject? = nil) {
        guard owner == nil || owner === self.owner else { return }
        isActive = false
        // It rests for the end of one match, not for the games after it.
        isMusicPaused = false
        output.stop(closingSession: true)
    }

    /// Call after the music switch changed.
    func updateMusic() {
        output.setMusic(playing: isActive && !isMusicMuted && FeedbackSettings.music.isOn && !isMusicPaused)
    }

    func newMatch() {
        isMusicPaused = false
        updateMusic()
    }

    /// - Parameter owner: whose cue it is. Someone who was left while something still moved is not heard
    ///   any more, nor does their win stop the music of the next game. Nil is heard whoever has the sound.
    func play(_ cue: Cue, for owner: AnyObject? = nil) {
        guard isActive, owner == nil || owner === self.owner else { return }
        switch cue {
        case .toss:
            sound(next(of: [.throw1, .throw2]), 0.7)
            // Wakes the Taptic Engine, so the first knock is felt on time.
            if FeedbackSettings.haptics.isOn { [thud, clack].forEach { $0.prepare() } }
        case .impact(let impact, let material):
            let strength = impact.strength
            switch impact.kind {
            case .floor:
                sound(next(of: [.mat1, .mat2]), strength.squareRoot())
                // Birch on straw still rings a little when it lands hard.
                if strength > 0.3 { sound(next(of: material.floorKnocks), 0.45 * strength) }
                if strength > 0.15 { feel(thud, strength) }
            case .object:
                sound(next(of: material.knocks), strength.squareRoot())
                feel(clack, max(0.3, strength))
            }
        case .settled: sound(.chime, 0.4)
        case .puppet(let own):
            sound(own ?? next(of: [.clack1, .clack3, .clack5]), own == nil ? 0.4 : 0.7)
            feel(clack, 0.5)
        case .piecePlaced:
            sound(.clack4, 0.35)
            feel(clack, 0.4)
        case .capture:
            sound(.capture, 0.8)
            feel(heavy, 1)
        case .win:
            isMusicPaused = true
            updateMusic()
            sound(.jing, 0.8)
            sound(.win, 0.7)
            if FeedbackSettings.haptics.isOn { outcome.notificationOccurred(.success) }
        }
    }

    private func sound(_ sound: Sound, _ volume: Float) {
        if FeedbackSettings.sound.isOn { output.play(sound, volume: volume) }
    }

    private func feel(_ generator: UIImpactFeedbackGenerator, _ strength: Float) {
        if FeedbackSettings.haptics.isOn { generator.impactOccurred(intensity: CGFloat(strength)) }
    }

    /// Takes turns, so the same recording is not heard twice in a row.
    private func next(of sounds: [Sound]) -> Sound {
        turns[sounds, default: -1] += 1
        return sounds[turns[sounds]! % sounds.count]
    }
}

private extension GameFeedback.Material {
    /// Against each other.
    var knocks: [Sound] {
        switch self {
        case .yut: [.clack1, .clack5, .clack3, .clack4, .clack2]
        case .die: [.dice1, .dice2]
        case .juryeonggu: [.juryeonggu]
        }
    }

    /// On the mat, over the thud of the straw.
    var floorKnocks: [Sound] {
        switch self {
        case .yut: [.clack1, .clack4, .clack2, .clack5]
        case .die: [.dice1, .dice2]
        case .juryeonggu: [.juryeonggu]
        }
    }
}

/// The switches on the settings screen. The names are what is stored, so they must stay.
enum FeedbackSettings: String, CaseIterable {
    case sound, music, haptics

    /// On until somebody switches it off.
    var isOn: Bool { UserDefaults.standard.object(forKey: rawValue) == nil || UserDefaults.standard.bool(forKey: rawValue) }
}
