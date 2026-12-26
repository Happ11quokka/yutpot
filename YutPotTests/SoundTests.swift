import AVFoundation
import Testing
@testable import YutPot

/// When the game may be heard. What it sounds like is for ears.
@Suite(.serialized) struct SoundTests {
    private final class FakeOutput: SoundOutput {
        var hasMusic = false
        func start(sounds: [Sound]) {}
        func stop(closingSession: Bool) { hasMusic = false }
        func play(_ sound: Sound, volume: Float) {}
        func setMusic(playing: Bool) { hasMusic = playing }
    }

    @Test func musicRestsAfterAWinOnlyUntilTheMatchIsLeft() throws {
        try #require(FeedbackSettings.music.isOn, "as it is until somebody switches it off")
        let output = FakeOutput(), feedback = GameFeedback(iPhone: output, airPods: FakeOutput())
        feedback.start(holdingAirPods: false)
        #expect(output.hasMusic)
        feedback.play(.win)
        #expect(!output.hasMusic)
        feedback.start(holdingAirPods: false)
        #expect(!output.hasMusic, "Control Center came and went")
        feedback.stop()
        feedback.start(holdingAirPods: false)
        #expect(output.hasMusic, "the next game")
        feedback.play(.win)
        feedback.newMatch()
        #expect(output.hasMusic)
    }

    @Test func aScreenThatClosesLateDoesNotSilenceTheNextOne() throws {
        try #require(FeedbackSettings.music.isOn)
        final class Screen {}
        let output = FakeOutput(), feedback = GameFeedback(iPhone: output, airPods: FakeOutput()), book = Screen(), game = Screen()
        feedback.start(holdingAirPods: false, for: book)
        feedback.start(holdingAirPods: false, for: game)
        feedback.stop(for: book)
        #expect(output.hasMusic && feedback.isActive)
        feedback.stop(for: game)
        #expect(!output.hasMusic && !feedback.isActive)
    }

    @Test func aWinThatComesAfterLeavingDoesNotSilenceTheNextGame() throws {
        try #require(FeedbackSettings.music.isOn)
        final class Screen {}
        let output = FakeOutput(), feedback = GameFeedback(iPhone: output, airPods: FakeOutput()), left = Screen(), next = Screen()
        feedback.start(holdingAirPods: false, for: left)
        feedback.stop(for: left)
        feedback.play(.win, for: left)
        feedback.start(holdingAirPods: false, for: next)
        #expect(output.hasMusic, "the pieces arrived between two games")
        feedback.play(.win, for: left)
        #expect(output.hasMusic, "or during the next one")
        feedback.play(.win, for: next)
        #expect(!output.hasMusic)
    }

    /// Without headphones, as in the simulator: the held session would play through the silent switch.
    @Test func gameSoundsStayOutOfTheSpeakerWhileTheAirPodsAreHeld() async throws {
        try #require(!SharedAudioSession.isOnHeadphones)
        GameFeedback.shared.stop()
        let engine = AVAudioEngine(), output = EngineSoundOutput(ownsSession: false, engine: engine)
        engine.mainMixerNode.outputVolume = 0
        output.start(sounds: Sound.allCases)
        try await Task.sleep(for: .seconds(0.5))
        #expect(!engine.isRunning, "nobody holds the AirPods yet")
        try await Task.detached { try SharedAudioSession.holdForAirPods() }.value
        try await wait { engine.isRunning }
        for _ in 0..<8 { output.play(.win, volume: 1) }
        #expect(try await !isHeard(engine))
        output.stop(closingSession: false)
        try await wait { !engine.isRunning }
        await Task.detached { SharedAudioSession.letGoOfAirPods() }.value
    }

    @Test func musicRestsWhileABookIsOpenAndComesBackForTheGame() throws {
        try #require(FeedbackSettings.music.isOn)
        let output = FakeOutput(), feedback = GameFeedback(iPhone: output, airPods: FakeOutput())
        feedback.start(holdingAirPods: false)
        feedback.isMusicMuted = true
        #expect(!output.hasMusic && feedback.isActive, "over a game too")
        feedback.isMusicMuted = false
        #expect(output.hasMusic)
    }

    /// Whether anything but silence comes out of the engine's players within two seconds.
    private func isHeard(_ engine: AVAudioEngine) async throws -> Bool {
        nonisolated final class Loudest: @unchecked Sendable { let lock = NSLock(); var value: Float = 0 }
        let loudest = Loudest(), players = engine.attachedNodes.compactMap { $0 as? AVAudioPlayerNode }
        for player in players {
            player.installTap(onBus: 0, bufferSize: 4096, format: nil) { @Sendable buffer, _ in
                guard let samples = buffer.floatChannelData?[0] else { return }
                let peak = (0..<Int(buffer.frameLength)).map { abs(samples[$0]) }.max() ?? 0
                loudest.lock.withLock { loudest.value = max(loudest.value, peak) }
            }
        }
        defer { players.forEach { $0.removeTap(onBus: 0) } }
        for _ in 0..<20 {
            try await Task.sleep(for: .seconds(0.1))
            if loudest.lock.withLock({ loudest.value }) > 0.0001 { return true }
        }
        return false
    }

    private func wait(for condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .seconds(0.1)) }
        #expect(condition())
    }

    /// As when headphones come or go: the engine stops by itself and then says that something changed.
    private func stopByItself(_ engine: AVAudioEngine) {
        engine.stop()
        NotificationCenter.default.post(name: .AVAudioEngineConfigurationChange, object: engine)
    }

    @Test func musicComesBackAfterTheEngineStoppedByItself() async throws {
        GameFeedback.shared.stop()
        let engine = AVAudioEngine(), output = EngineSoundOutput(ownsSession: true, engine: engine)
        engine.mainMixerNode.outputVolume = 0
        output.start(sounds: [])
        output.setMusic(playing: true)
        try await wait { engine.isRunning }
        #expect(try await isHeard(engine))
        for _ in 0..<2 {
            stopByItself(engine)
            try await wait { engine.isRunning }
            #expect(try await isHeard(engine))
        }
        output.stop(closingSession: true)
        try await wait { !engine.isRunning }
    }

    @Test func aLateChangeDoesNotTakeTheSessionFromTheAirPods() async throws {
        GameFeedback.shared.stop()
        let engine = AVAudioEngine(), output = EngineSoundOutput(ownsSession: true, engine: engine)
        engine.mainMixerNode.outputVolume = 0
        output.start(sounds: [])
        try await wait { engine.isRunning }
        #expect(AVAudioSession.sharedInstance().category == .ambient)

        try SharedAudioSession.holdForAirPods()
        stopByItself(engine)
        try await Task.sleep(for: .seconds(1))
        #expect(AVAudioSession.sharedInstance().category == .playback && !engine.isRunning)
        output.stop(closingSession: true)
        try await Task.sleep(for: .seconds(0.5))
        #expect(AVAudioSession.sharedInstance().category == .playback)

        output.start(sounds: [])
        try await Task.sleep(for: .seconds(0.5))
        #expect(!engine.isRunning, "still theirs")
        SharedAudioSession.letGoOfAirPods()
        try await wait { engine.isRunning }
        #expect(AVAudioSession.sharedInstance().category == .ambient)
        output.stop(closingSession: true)
        try await wait { !engine.isRunning }
    }
}
