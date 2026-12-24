import Foundation
import Observation
import RealityKit
import ThrowDetection
import ThrowScene
import YutnoriRules

/// Shake or button -> one `Throw` -> two sticks on the table -> their faces -> after two rounds a result.
@Observable
final class YutThrowModel {
    enum Phase { case ready, shaking, rolling }

    private(set) var phase = Phase.ready
    private(set) var toss = YutToss()
    /// The last shake could not be read; say so instead of leaving a silent screen.
    private(set) var missedShake = false
    let canShake: Bool
    /// False while a person's throw would mean nothing, such as when a piece has to be moved
    /// first or the computer has the turn.
    var acceptsThrows = true

    @ObservationIgnored let table = ThrowTable()
    @ObservationIgnored private let motion = PhoneMotion()
    @ObservationIgnored private var detector = ThrowDetector(config: .iPhoneShake)
    /// Every stick still on the table.
    @ObservationIgnored private var sticks: [ThrownObject] = []

    init() { canShake = motion.isAvailable }

    func start() {
        detector = ThrowDetector(config: .iPhoneShake)
        motion.start { [weak self] in self?.receive($0) }
    }

    func stop() {
        motion.stop()
        if phase == .shaking { phase = .ready }
    }

    func receive(_ sample: MotionSample) { handle(detector.add(sample)) }

    func pressThrowButton() { if acceptsThrows { makeThrow(.button) } }

    /// The computer's press of the same button, while people's throws are not accepted.
    func throwForComputer() { makeThrow(.button) }

    /// Call on every scene update.
    func update(deltaTime: Double) {
        handle(detector.checkForSilence(now: ProcessInfo.processInfo.systemUptime))
        guard let faces = table.update(deltaTime: deltaTime) else { return }
        // The marked stick is the second of the first pair.
        let isFirstPair = sticks.count == 2
        toss.add(faces.enumerated().map { i, face in
            YutStick(isFlatUp: face == YutStickObject.flatFace, isMarked: isFirstPair && i == 1)
        })
        phase = .ready
    }

    private func handle(_ event: ThrowDetector.Event?) {
        // A shake that started while sticks rolled must not throw the next pair.
        switch event {
        case .launched where phase == .ready && acceptsThrows:
            phase = .shaking
            missedShake = false
        case .thrown(let input) where phase == .shaking && acceptsThrows:
            makeThrow(input)
        case .missed where phase == .shaking:
            phase = .ready
            missedShake = true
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
        let pair = [YutStickObject.make(isMarked: false), YutStickObject.make(isMarked: sticks.isEmpty)]
        sticks += pair
        missedShake = false
        phase = .rolling
        table.throwObjects(pair, with: input)
    }
}
