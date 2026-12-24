import AVFoundation

/// The sound effects, by file name.
enum Sound: String, CaseIterable {
    case throw1 = "throw-1", throw2 = "throw-2"
    case clack1 = "clack-1", clack2 = "clack-2", clack3 = "clack-3", clack4 = "clack-4", clack5 = "clack-5"
    case mat1 = "mat-1", mat2 = "mat-2"
    case capture, win

    /// The mat recordings go on with small bounces of their own. The simulation has the real
    /// ones, so only the first knock is used.
    fileprivate var longest: Double? {
        switch self {
        case .mat1, .mat2: 0.12
        default: nil
        }
    }
}

/// Where the sound goes. The one place that touches the audio session.
protocol SoundOutput: AnyObject {
    /// Called again whenever a game comes back to the front or `ownsSession` changes.
    /// - Parameter ownsSession: when false, the audio session must be left exactly as it is.
    func start(sounds: [Sound], ownsSession: Bool)
    func stop()
    func play(_ sound: Sound, volume: Float)
    func setMusic(playing: Bool)
}

/// Plays through whatever the iPhone plays through now.
///
/// Its own session is ambient: the game can be played without sound, so the silent switch
/// silences it and music from another app goes on. In that case our own music stays off.
final class EngineSoundOutput: SoundOutput {
    private let engine = AVAudioEngine()
    private let players = (0..<8).map { _ in AVAudioPlayerNode() }
    private let musicPlayer = AVAudioPlayerNode()
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var music: AVAudioFile?
    private var nextPlayer = 0
    private var wantsMusic = false
    private var isStarted = false
    private var ownsSession = true
    private var observers: [any NSObjectProtocol] = []

    private static let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!

    func start(sounds: [Sound], ownsSession: Bool) {
        if buffers.isEmpty { prepare(sounds) }
        if isStarted, ownsSession != self.ownsSession {
            // Whoever had the session may have stopped the engine without its noticing.
            musicPlayer.stop()
            engine.stop()
        }
        self.ownsSession = ownsSession
        isStarted = true
        run()
    }

    func stop() {
        isStarted = false
        musicPlayer.stop()
        engine.stop()
        if ownsSession { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
    }

    func play(_ sound: Sound, volume: Float) {
        guard engine.isRunning, let buffer = buffers[sound] else { return }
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
        listen(AVAudioSession.silenceSecondaryAudioHintNotification) { $0.updateMusic() }
    }

    private func listen(_ name: Notification.Name, from object: AnyObject? = nil, _ act: @escaping @MainActor (EngineSoundOutput) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { act(self) } }
        })
    }

    private func run() {
        guard isStarted, !engine.isRunning else { return }
        if ownsSession {
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient)
            // Fails during a call. The end of the interruption brings us back here.
            guard (try? session.setActive(true)) != nil else { return }
        }
        guard (try? engine.start()) != nil else { return }
        updateMusic()
    }

    private func updateMusic() {
        let plays = wantsMusic && engine.isRunning && !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        guard plays != musicPlayer.isPlaying else { return }
        guard plays else { return musicPlayer.stop() }
        // Always one round ahead, so there is no gap between two.
        scheduleMusic()
        scheduleMusic()
        musicPlayer.play()
    }

    private func scheduleMusic() {
        guard let music else { return }
        musicPlayer.scheduleFile(music, at: nil) { [weak self] in
            Task { @MainActor in
                // Stopping also ends a round.
                if let self, self.musicPlayer.isPlaying { self.scheduleMusic() }
            }
        }
    }

    /// The whole recording in memory, in stereo, so that it starts at once.
    private static func load(_ sound: Sound) -> AVAudioPCMBuffer? {
        guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav"),
              let file = try? AVAudioFile(forReading: url),
              let recording = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: recording)) != nil,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: recording.frameLength),
              let from = recording.floatChannelData, let to = buffer.floatChannelData else { return nil }
        let count = min(Int(recording.frameLength), sound.longest.map { Int($0 * format.sampleRate) } ?? .max)
        let fade = sound.longest == nil ? 0 : count / 3
        for channel in 0..<2 {
            let source = from[min(channel, Int(recording.format.channelCount) - 1)]
            for i in 0..<count { to[channel][i] = source[i] * min(1, Float(count - i) / Float(max(fade, 1))) }
        }
        buffer.frameLength = AVAudioFrameCount(count)
        return buffer
    }
}
