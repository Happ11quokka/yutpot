import Foundation
import Observation
import RealityKit
import Signals
import SwiftUI
import ThrowDetection
import ThrowScene

/// Shake, AirPods or button -> one `Throw` -> objects on the table -> the faces they show.
/// What is thrown and what the faces mean is up to the subclass.
@Observable
class Thrower {
    enum Phase { case ready, shaking, rolling }

    private(set) var phase = Phase.ready
    /// The last shake or toss could not be read; say so instead of leaving a silent screen.
    private(set) var missedThrow = false
    let input: ThrowInput
    /// False while a person's throw would mean nothing, such as when a piece has to be moved
    /// first or the computer has the turn.
    var acceptsThrows = true
    /// Whether something lies over the table, such as a sheet. The screen that shows the table knows.
    @ObservationIgnored var isCovered: () -> Bool = { false }

    @ObservationIgnored let table: ThrowTable
    /// What the throws are for, in the records of use.
    let place: UsageEvent.Place
    /// The computer made the last throw.
    @ObservationIgnored private(set) var isComputers = false
    /// The input and the sound are shared, so a screen that closes late must not take them from the next one.
    @ObservationIgnored private static weak var active: Thrower?

    init(input: ThrowInput, table: ThrowTable, material: GameFeedback.Material, place: UsageEvent.Place) {
        self.input = input
        self.place = place
        self.table = table
        table.onImpact = { GameFeedback.shared.play(.impact($0, of: material)) }
    }

    // MARK: For the subclass

    /// What the screen says above the table: the result, or what to throw.
    var title: LocalizedStringResource { "" }
    /// One throw is done and another one completes it.
    var isHalfDone: Bool { false }
    /// Puts the objects of one throw on the table and throws them.
    func throwObjects(with input: Throw) {}
    /// They came to rest.
    func landed(showing faces: [Int]) {}

    // MARK: For the screen

    func start() {
        Self.active = self
        input.onEvent = { [weak self] in self?.handle($0) }
        input.start()
        startFeedback()
    }

    /// Call again when the AirPods are taken hold of or let go: meanwhile the audio session is theirs.
    func startFeedback() { GameFeedback.shared.start(holdingAirPods: input.airPods.isHeld, for: self) }

    /// Something covers the app, but it is still on the screen.
    func pause() {
        if Self.active === self { input.pause() }
        if phase == .shaking { phase = .ready }
    }

    func stop() {
        pause()
        guard Self.active === self else { return }
        Self.active = nil
        input.stop()
        GameFeedback.shared.stop(for: self)
    }

    func pressThrowButton() { if acceptsThrows { makeThrow(.button, by: .button) } }

    /// The computer's press of the same button, while people's throws are not accepted.
    func throwForComputer() { makeThrow(.button, by: nil) }

    /// Call on every scene update.
    func update(deltaTime: Double) {
        guard let faces = table.update(deltaTime: deltaTime) else { return }
        landed(showing: faces)
        phase = .ready
    }

    private func handle(_ event: ThrowDetector.Event) {
        // Nobody means to throw at a table that cannot be seen.
        let isListening = acceptsThrows && !isCovered()
        // A shake that started while something rolled must not throw again.
        switch event {
        case .launched where phase == .ready && isListening:
            phase = .shaking
            missedThrow = false
        case .thrown(let input) where phase == .shaking:
            // Something may have opened meanwhile.
            if isListening { makeThrow(input, by: .init(self.input.kind)) } else { phase = .ready }
        case .missed where phase == .shaking:
            phase = .ready
            missedThrow = isListening
            if isListening { Usage.shared.log(.throwMissed(place, .init(input.kind))) }
        default: break
        }
    }

    /// The one way anything gets thrown, whatever asked for it.
    /// - Parameter means: nil for the computer.
    private func makeThrow(_ input: Throw, by means: UsageEvent.Means?) {
        guard phase != .rolling else { return }
        isComputers = means == nil
        if let means { Usage.shared.log(.thrown(place, means)) }
        missedThrow = false
        phase = .rolling
        table.glides = !UIAccessibility.isReduceMotionEnabled
        throwObjects(with: input)
        GameFeedback.shared.play(.toss)
    }
}
