import Foundation
import Observation

/// Which AirPod the readings come from. Only one of the two sends at a time.
public enum AirPodsSide: Sendable { case left, right }

public enum AirPodsPermission: Sendable {
    case notAsked, allowed, denied
    /// Motion access is off for the whole iPhone.
    case fitnessTrackingOff
}

public enum AirPodsEvent: Sendable {
    /// Motion-capable headphones were connected or disconnected.
    case connected, disconnected
    /// The side is nil when the headphones do not say.
    case sample(MotionSample, AirPodsSide?)
}

/// The real AirPods, or a stand-in for tests and the simulator.
@MainActor public protocol AirPodsSource: AnyObject {
    var permission: AirPodsPermission { get }
    /// Whether the iPhone's sound goes to Bluetooth headphones right now. Readings stop when it moves away.
    var hasSoundRoute: Bool { get }
    /// Starts the readings. Asks for permission if nobody has yet.
    func start(_ receive: @escaping @MainActor (AirPodsEvent) -> Void)
    /// Keeps the iPhone's sound on the AirPods, without which no readings come. Stops the sound of other apps.
    func hold()
    func letGo()
    /// Asks for readings again after they went silent.
    func restart()
    func stop()
}

/// Works out what is going on with the AirPods from the few things iOS tells an app.
/// iOS never says "another device took them" or "this model has no sensor"; both are conclusions made here.
@MainActor @Observable
public final class AirPodsLink {
    public enum Status: Equatable, Sendable {
        case permissionNotAsked, permissionDenied, fitnessTrackingOff
        case notConnected
        /// They were connected and now are not: in the case, out of range or with another device.
        case disconnected
        /// Something just changed; give it a moment before calling it a problem.
        case waiting
        /// Connected, and they hold the sound, but no readings come.
        case noData
        /// Other headphones hold the sound and never showed up as ones with a motion sensor.
        case unsupportedHeadphones
        /// Connected, but the sound left them.
        case takenByOtherDevice
        case streaming(AirPodsSide?)
    }

    public private(set) var status = Status.notConnected
    public private(set) var isConnected = false
    /// The iPhone's sound is kept on them, so the sound of other apps has stopped.
    public private(set) var isHeld = false
    /// Being shaken or thrown right now.
    public private(set) var isMoving = false

    public var isStreaming: Bool { if case .streaming = status { true } else { false } }
    public var side: AirPodsSide? { if case .streaming(let side) = status { side } else { nil } }

    /// No reading for this long means the stream stopped. The longest gap recorded was 0.14 s.
    static let silence = 1.0
    /// How long a silent state may last before it is called a problem.
    static let patience = 2.0
    static let restartEvery = 3.0
    /// Faster than handling them carefully, slower than any shake or toss.
    static let movingSpin = 3.0

    @ObservationIgnored private let source: any AirPodsSource
    @ObservationIgnored private let now: () -> TimeInterval
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored private var wasConnected = false
    @ObservationIgnored private var lastSignals: (permission: AirPodsPermission, hasSoundRoute: Bool)?
    @ObservationIgnored private var lastSample: (arrival: TimeInterval, side: AirPodsSide?)?
    @ObservationIgnored private var lastFast: TimeInterval?
    @ObservationIgnored private var lastChange: TimeInterval = 0
    @ObservationIgnored private var lastStart: TimeInterval = 0
    @ObservationIgnored private var receive: (@MainActor (MotionSample, AirPodsSide?) -> Void)?

    init(source: any AirPodsSource, now: @escaping () -> TimeInterval) {
        self.source = source
        self.now = now
    }

    /// Without `asking`, does nothing until permission was given, so that no system alert
    /// appears before the person asked for AirPods.
    func start(asking: Bool, _ receive: @escaping @MainActor (MotionSample, AirPodsSide?) -> Void) {
        self.receive = receive
        if !isRunning, asking || source.permission == .allowed {
            isRunning = true
            (lastChange, lastStart) = (now(), now())
            source.start { [weak self] in self?.handle($0) }
        }
        update()
    }

    func stop() {
        guard isRunning else { return }
        letGo()
        source.stop()
        isRunning = false
        (isConnected, wasConnected, lastSample, lastFast) = (false, false, nil, nil)
        update()
    }

    /// Call regularly: most trouble shows as nothing happening.
    func update() {
        let now = now(), signals = (permission: source.permission, hasSoundRoute: source.hasSoundRoute)
        if let lastSignals, lastSignals != signals { lastChange = now }
        lastSignals = signals

        if isRunning, signals.permission == .denied || signals.permission == .fitnessTrackingOff {
            // Refused. `start` tries again.
            letGo()
            source.stop()
            isRunning = false
        }
        if isRunning, signals.permission == .allowed,
           now - max(lastStart, lastSample?.arrival ?? 0) >= Self.restartEvery {
            lastStart = now
            source.restart()
        }
        let new = status(signals.permission, hasSoundRoute: signals.hasSoundRoute, now: now)
        if status != new { status = new }
        if isHeld != needsHold(new, hasSoundRoute: signals.hasSoundRoute) {
            if isHeld { letGo() } else {
                isHeld = true
                source.hold()
            }
        }
        updateMoving()
    }

    private func letGo() {
        guard isHeld else { return }
        isHeld = false
        source.letGo()
    }

    private func needsHold(_ status: Status, hasSoundRoute: Bool) -> Bool {
        guard isRunning else { return false }
        return switch status {
        case .streaming, .noData, .takenByOtherDevice: true
        // Headphones that hold the sound may turn out to be AirPods. Those that just left may come back.
        case .waiting: isHeld || isConnected || hasSoundRoute
        case .permissionNotAsked, .permissionDenied, .fitnessTrackingOff, .notConnected, .disconnected, .unsupportedHeadphones: false
        }
    }

    private func updateMoving() {
        let moving = lastFast.map { now() - $0 < 0.25 } ?? false
        if isMoving != moving { isMoving = moving }
    }

    private func status(_ permission: AirPodsPermission, hasSoundRoute: Bool, now: TimeInterval) -> Status {
        switch permission {
        case .notAsked: return .permissionNotAsked
        case .denied: return .permissionDenied
        case .fitnessTrackingOff: return .fitnessTrackingOff
        case .allowed: break
        }
        // Readings are proof, whatever the other signals say.
        if let lastSample, now - lastSample.arrival < Self.silence { return .streaming(lastSample.side) }
        if wasConnected, !isConnected, !hasSoundRoute { return .disconnected }
        if isRunning, now - max(lastChange, lastSample?.arrival ?? 0) < Self.patience { return .waiting }
        if isConnected { return hasSoundRoute ? .noData : .takenByOtherDevice }
        if wasConnected { return .disconnected }
        return hasSoundRoute ? .unsupportedHeadphones : .notConnected
    }

    private func handle(_ event: AirPodsEvent) {
        guard isRunning else { return }
        switch event {
        case .connected:
            (isConnected, wasConnected, lastChange) = (true, true, now())
            update()
        case .disconnected:
            (isConnected, lastSample, lastChange) = (false, nil, now())
            update()
        case .sample(let sample, let side):
            if !isConnected { (isConnected, wasConnected) = (true, true) }
            lastSample = (now(), side)
            if sample.spin > Self.movingSpin { lastFast = now() }
            // Fifty times a second, so ask iOS about the rest only when something is new.
            if status == .streaming(side) { updateMoving() } else { update() }
            receive?(sample, side)
        }
    }
}
