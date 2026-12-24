import Foundation
import Observation
import RealityKit
import ThrowDetection
import ThrowScene
import YutnoriRules

/// Shake, AirPods or button -> one `Throw` -> two sticks on the table -> their faces -> after two rounds a result.
@Observable
final class YutThrowModel {
    enum Phase { case ready, shaking, rolling }

    private(set) var phase = Phase.ready
    private(set) var toss = YutToss()
    /// The last shake or toss could not be read; say so instead of leaving a silent screen.
    private(set) var missedThrow = false
    let input: ThrowInput
    /// False while a throw would mean nothing, such as when a piece has to be moved first.
    var acceptsThrows = true

    @ObservationIgnored let table = ThrowTable()
    /// Every stick still on the table.
    @ObservationIgnored private var sticks: [ThrownObject] = []

    init(input: ThrowInput = .shared) {
        self.input = input
        table.onImpact = { GameFeedback.shared.play(.impact($0)) }
        // Ready to be picked up. Seeing them also puts their models on the graphics chip before the first throw.
        sticks = (0..<4).map { YutSticks.make(isMarked: $0 == 1) }
        table.layOut(sticks, faces: [1, 0, 1, 0])
    }

    func start() {
        input.onEvent = { [weak self] in self?.handle($0) }
        input.start()
        startFeedback()
    }

    /// Call again when what people throw with changes: while AirPods are held on to, the audio session is theirs.
    func startFeedback() { GameFeedback.shared.start(ownsSession: input.kind != .airPods) }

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

    func pressThrowButton() { makeThrow(.button) }

    /// Call on every scene update.
    func update(deltaTime: Double) {
        guard let faces = table.update(deltaTime: deltaTime) else { return }
        // The marked stick is the second of the first pair.
        let isFirstPair = sticks.count == 2
        toss.add(faces.enumerated().map { i, face in
            YutStick(isFlatUp: face == YutStickObject.flatFace, isMarked: isFirstPair && i == 1)
        })
        phase = .ready
    }

    private func handle(_ event: ThrowDetector.Event) {
        // A shake that started while sticks rolled must not throw the next pair.
        switch event {
        case .launched where phase == .ready && acceptsThrows:
            phase = .shaking
            missedThrow = false
        case .thrown(let input) where phase == .shaking:
            makeThrow(input)
        case .missed where phase == .shaking:
            phase = .ready
            missedThrow = true
        default: break
        }
    }

    /// The one way sticks get thrown, whatever asked for it.
    private func makeThrow(_ input: Throw) {
        guard phase != .rolling, acceptsThrows else { return }
        if sticks.count == 2 {
            table.setAside(sticks)
        } else {
            sticks.forEach { $0.entity.removeFromParent() }
            sticks = []
            toss = YutToss()
        }
        let pair = [YutSticks.make(isMarked: false), YutSticks.make(isMarked: sticks.isEmpty)]
        sticks += pair
        missedThrow = false
        phase = .rolling
        table.throwObjects(pair, with: input)
        GameFeedback.shared.play(.toss)
    }
}
