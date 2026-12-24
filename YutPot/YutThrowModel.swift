import Foundation
import Observation
import RealityKit
import ThrowDetection
import ThrowScene
import YutnoriRules

/// Shake, AirPods or button -> one `Throw` -> two sticks on the table -> their faces -> after two rounds a result.
/// A fortune throws all four at once, so one round is enough.
@Observable
final class YutThrowModel {
    enum Phase { case ready, shaking, rolling }

    private(set) var phase = Phase.ready
    private(set) var toss = YutToss()
    /// The last shake or toss could not be read; say so instead of leaving a silent screen.
    private(set) var missedThrow = false
    let input: ThrowInput
    let throwsAllAtOnce: Bool
    /// False while a person's throw would mean nothing, such as when a piece has to be moved
    /// first or the computer has the turn.
    var acceptsThrows = true

    @ObservationIgnored let table = ThrowTable()
    /// Every stick still on the table.
    @ObservationIgnored private var sticks: [ThrownObject] = []

    init(input: ThrowInput = .shared, throwsAllAtOnce: Bool = false) {
        self.input = input
        self.throwsAllAtOnce = throwsAllAtOnce
        table.onImpact = { GameFeedback.shared.play(.impact($0)) }
        // Ready to be picked up. Seeing them also puts their models on the graphics chip before the first throw.
        sticks = (0..<4).map { YutSticks.make(isMarked: $0 == 1) }
        table.lay(sticks, showing: [1, 0, 1, 0], gap: 0.2)
    }

    /// Lays out the first two sticks of a throw that was left half done, so the next pair completes it.
    func resume(after pair: [YutStick]) {
        toss = YutToss()
        toss.add(pair)
        sticks.forEach { $0.entity.removeFromParent() }
        sticks = pair.map { YutSticks.make(isMarked: $0.isMarked) }
        table.lay(sticks, showing: pair.map { $0.isFlatUp ? YutStickObject.flatFace : 1 - YutStickObject.flatFace })
    }

    func start() {
        input.onEvent = { [weak self] in self?.handle($0) }
        input.start()
        startFeedback()
    }

    /// Call again when what people throw with changes: while AirPods are held on to, the audio session is theirs.
    func startFeedback() { GameFeedback.shared.start(throwingAirPods: input.kind == .airPods) }

    /// Something covers the app, but it is still on the screen.
    func pause() {
        input.pause()
        if phase == .shaking { phase = .ready }
    }

    func stop() {
        pause()
        input.stop()
        GameFeedback.shared.stop()
    }

    func pressThrowButton() { if acceptsThrows { makeThrow(.button) } }

    /// The computer's press of the same button, while people's throws are not accepted.
    func throwForComputer() { makeThrow(.button) }

    /// Call on every scene update.
    func update(deltaTime: Double) {
        guard let faces = table.update(deltaTime: deltaTime) else { return }
        // The marked stick is the second of the first pair, or of the four.
        let isFirst = sticks.count == 2 || throwsAllAtOnce
        toss.add(faces.enumerated().map { i, face in
            YutStick(isFlatUp: face == YutStickObject.flatFace, isMarked: isFirst && i == 1)
        })
        phase = .ready
    }

    private func handle(_ event: ThrowDetector.Event) {
        // A shake that started while sticks rolled must not throw the next pair.
        switch event {
        case .launched where phase == .ready && acceptsThrows:
            phase = .shaking
            missedThrow = false
        case .thrown(let input) where phase == .shaking && acceptsThrows:
            makeThrow(input)
        case .missed where phase == .shaking:
            phase = .ready
            missedThrow = true
        default: break
        }
    }

    /// The one way sticks get thrown, whatever asked for it.
    private func makeThrow(_ input: Throw) {
        guard phase != .rolling else { return }
        if sticks.count == 2 {
            table.setAside(sticks)
        } else {
            sticks.forEach { $0.entity.removeFromParent() }
            sticks = []
            toss = YutToss()
        }
        let count = throwsAllAtOnce ? 4 : 2, isFirst = sticks.isEmpty
        let thrown = (0..<count).map { YutSticks.make(isMarked: isFirst && $0 == 1, thrownWith: count) }
        sticks += thrown
        missedThrow = false
        phase = .rolling
        table.throwObjects(thrown, with: input)
        GameFeedback.shared.play(.toss)
    }
}
