import AVFoundation

/// The sound effects, by file name.
nonisolated enum Sound: String, CaseIterable {
    case throw1 = "throw-1", throw2 = "throw-2"
    case clack1 = "clack-1", clack2 = "clack-2", clack3 = "clack-3", clack4 = "clack-4", clack5 = "clack-5"
    case mat1 = "mat-1", mat2 = "mat-2"
    case dice1 = "dice-1", dice2 = "dice-2", juryeonggu = "juryeonggu-1"
    case capture, win, chime, jing

    var url: URL { Bundle.main.url(forResource: rawValue, withExtension: "wav")! }

    /// The mat and dice recordings go on with small bounces of their own. The simulation has the real
    /// ones, so only the first knock is used.
    fileprivate var longest: Double? {
        switch self {
        case .mat1, .mat2, .dice1, .dice2, .juryeonggu: 0.12
        default: nil
        }
    }

    /// Where the knock to use begins: that recording is of a whole roll, and its clearest one comes late.
    fileprivate var start: Double { self == .juryeonggu ? 1.772 : 0 }
}

/// Where the sound goes.
protocol SoundOutput: AnyObject {
    /// Called again whenever a game comes back to the front.
    func start(sounds: [Sound])
    /// - Parameter closingSession: whether other apps may have the audio session now.
    func stop(closingSession: Bool)
    func play(_ sound: Sound, volume: Float)
    func setMusic(playing: Bool)
}

/// Plays through whatever the iPhone plays through now.
///
/// When it owns the audio session, that is ambient: the game can be played without sound, so the silent switch
/// silences it and music from another app goes on. In that case our own music stays off.
final class EngineSoundOutput: SoundOutput {
    private let engine: SoundEngine
    /// Opening the audio session waits for the system, sometimes for seconds. The screen must not wait with it.
    private let queue: DispatchQueue

    init(ownsSession: Bool, engine: AVAudioEngine = AVAudioEngine()) {
        queue = DispatchQueue(label: "sound", qos: .userInteractive)
        self.engine = SoundEngine(engine, ownsSession: ownsSession, queue: queue)
    }

    func start(sounds: [Sound]) { queue.async { [engine] in engine.start(sounds: sounds) } }
    func stop(closingSession: Bool) { queue.async { [engine] in engine.stop(closingSession: closingSession) } }
    func play(_ sound: Sound, volume: Float) { queue.async { [engine] in engine.play(sound, volume: volume) } }
    func setMusic(playing: Bool) { queue.async { [engine] in engine.setMusic(playing: playing) } }
}

/// The work of `EngineSoundOutput`. Everything in it runs on `queue`, which is what makes it safe to send there.
private nonisolated final class SoundEngine: @unchecked Sendable {
    private let engine: AVAudioEngine
    private let players = (0..<8).map { _ in AVAudioPlayerNode() }
    private let musicPlayer = AVAudioPlayerNode()
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var music: AVAudioFile?
    private var nextPlayer = 0
    private var wantsMusic = false
    private var isStarted = false
    /// Counts how often the music began, to tell the end of a round from an earlier time.
    private var musicStart = 0
    /// When false, this plays only while the audio session is held for the AirPods, and leaves it exactly as it is.
    private let ownsSession: Bool
    /// That session ignores the silent switch, so once the AirPods lost the sound nothing may come out of the iPhone.
    private var isOnHeadphones = false
    private let queue: DispatchQueue
    private var observers: [any NSObjectProtocol] = []

    private static let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!

    init(_ engine: AVAudioEngine, ownsSession: Bool, queue: DispatchQueue) {
        self.engine = engine
        self.ownsSession = ownsSession
        self.queue = queue
    }

    func start(sounds: [Sound]) {
        if buffers.isEmpty { prepare(sounds) }
        isStarted = true
        run()
    }

    func stop(closingSession: Bool) {
        isStarted = false
        // Whoever starts it next says so again.
        wantsMusic = false
        musicPlayer.stop()
        engine.stop()
        if ownsSession, closingSession { SharedAudioSession.closeAfterGame() }
    }

    func play(_ sound: Sound, volume: Float) {
        guard engine.isRunning, ownsSession || isOnHeadphones, let buffer = buffers[sound] else { return }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        player.play()
    }

    func setMusic(playing: Bool) {
        wantsMusic = playing
        updateMusic()
    }

    // MARK: Private

    private func prepare(_ sounds: [Sound]) {
        for player in players {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: Self.format)
        }
        for sound in sounds { buffers[sound] = Self.load(sound) }
        music = Bundle.main.url(forResource: "bgm", withExtension: "caf").flatMap { try? AVAudioFile(forReading: $0) }
        engine.attach(musicPlayer)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: music?.processingFormat)
        musicPlayer.volume = 0.35

        // The engine stops by itself when headphones come or go, or a call comes in.
        listen(.AVAudioEngineConfigurationChange, from: engine) { $0.run() }
        listen(AVAudioSession.interruptionNotification) { $0.run() }
        listen(AVAudioSession.routeChangeNotification) { $0.isOnHeadphones = SharedAudioSession.isOnHeadphones }
        listen(SharedAudioSession.didChangeHands) { $0.run() }
        listen(AVAudioSession.silenceSecondaryAudioHintNotification) { $0.updateMusic() }
    }

    private func listen(_ name: Notification.Name, from object: AnyObject? = nil, _ act: @escaping @Sendable (SoundEngine) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: object, queue: nil) { [weak self] _ in
            guard let self else { return }
            queue.async { act(self) }
        })
    }

    private func run() {
        isOnHeadphones = SharedAudioSession.isOnHeadphones
        guard isStarted, !engine.isRunning else { return }
        // Fails during a call. The end of the interruption brings us back here.
        guard ownsSession ? SharedAudioSession.openForGame() : SharedAudioSession.isHeldForAirPods else { return }
        // An engine that stopped by itself leaves its players saying that they play, and silent.
        musicPlayer.stop()
        guard (try? engine.start()) != nil else { return }
        updateMusic()
    }

    private func updateMusic() {
        let plays = wantsMusic && engine.isRunning && !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        guard plays != musicPlayer.isPlaying else { return }
        guard plays else { return musicPlayer.stop() }
        musicStart += 1
        // Always one round ahead, so there is no gap between two.
        scheduleMusic()
        scheduleMusic()
        musicPlayer.play()
    }

    private func scheduleMusic() {
        guard let music else { return }
        let start = musicStart
        musicPlayer.scheduleFile(music, at: nil) { [weak self] in
            guard let self else { return }
            // Stopping also ends a round.
            queue.async { if self.musicPlayer.isPlaying, self.musicStart == start { self.scheduleMusic() } }
        }
    }

    /// The whole recording in memory, in stereo, so that it starts at once.
    private static func load(_ sound: Sound) -> AVAudioPCMBuffer? {
        guard let file = try? AVAudioFile(forReading: sound.url),
              let recording = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: recording)) != nil,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: recording.frameLength),
              let from = recording.floatChannelData, let to = buffer.floatChannelData else { return nil }
        let skipped = Int(sound.start * recording.format.sampleRate)
        let count = min(Int(recording.frameLength) - skipped, sound.longest.map { Int($0 * format.sampleRate) } ?? .max)
        let fade = sound.longest == nil ? 0 : count / 3
        for channel in 0..<2 {
            let source = from[min(channel, Int(recording.format.channelCount) - 1)]
            for i in 0..<count { to[channel][i] = source[i + skipped] * min(1, Float(count - i) / Float(max(fade, 1))) }
        }
        buffer.frameLength = AVAudioFrameCount(count)
        return buffer
    }
}
