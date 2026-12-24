import Foundation

/// One motion reading, free of Core Motion so recordings can be replayed on a Mac.
public struct MotionSample: Equatable, Sendable {
    public var time: TimeInterval
    /// |gravity + userAcceleration| in g: about 1 at rest, near 0 in free fall.
    public var totalG: Double
    /// |rotationRate| in rad/s.
    public var spin: Double

    public init(time: TimeInterval, totalG: Double, spin: Double) {
        self.time = time
        self.totalG = totalG
        self.spin = spin
    }
}

/// Idle -> moving -> cooldown -> idle, where moving ends as a throw or a miss.
///
/// It never looks for the impact: at 25 Hz that peak can fall between two samples.
public struct ThrowDetector: Sendable {
    /// Starting points from the sensor prototype. Ticket 01's recordings will set the real values.
    public struct Config: Sendable {
        public var launchG = 1.8
        public var launchSpin = 8.0
        public var freeFallG = 0.45
        public var stillGDelta = 0.12
        public var stillSpin = 0.6
        public var stillHold = 0.35
        /// New launches are ignored for this long after a result; landing leaves residual readings.
        public var cooldown = 0.7
        /// A movement that has not come to rest by now is a miss.
        public var maxDuration = 6.0
        /// A stream silent for this long while moving is a miss.
        public var lostAfter = 1.5

        public init() {}
    }

    public enum Phase: Sendable { case idle, moving, cooldown }
    public enum Event: Equatable, Sendable { case launched, thrown(Throw), missed }

    public var config: Config
    public private(set) var phase = Phase.idle
    private var movement = Throw(peakG: 0, peakSpin: 0)
    private var startTime: TimeInterval = 0
    private var lastTime: TimeInterval = 0
    private var stillSince: TimeInterval?
    private var cooldownEnd: TimeInterval = 0

    public init(config: Config = Config()) { self.config = config }

    public mutating func add(_ s: MotionSample) -> Event? {
        // Whatever happened during a long gap is unknown, so do not call it a throw.
        if let missed = checkForSilence(now: s.time) { lastTime = s.time; return missed }
        lastTime = s.time

        let isLaunch = s.totalG > config.launchG || s.spin > config.launchSpin || s.totalG < config.freeFallG
        switch phase {
        case .cooldown:
            // Movement that carries on past the cooldown is still the old one.
            if s.time >= cooldownEnd, !isLaunch { phase = .idle }
            return nil
        case .idle:
            guard isLaunch else { return nil }
            phase = .moving
            startTime = s.time
            stillSince = nil
            movement = Throw(peakG: s.totalG, peakSpin: s.spin)
            return .launched
        case .moving:
            movement.peakG = max(movement.peakG, s.totalG)
            movement.peakSpin = max(movement.peakSpin, s.spin)
            if abs(s.totalG - 1) < config.stillGDelta, s.spin < config.stillSpin {
                let since = stillSince ?? s.time
                stillSince = since
                if s.time - since >= config.stillHold { return finish(.thrown(movement), at: s.time) }
            } else {
                stillSince = nil
            }
            return s.time - startTime > config.maxDuration ? finish(.missed, at: s.time) : nil
        }
    }

    /// Call regularly with the samples' clock, so a stream that went silent is noticed.
    public mutating func checkForSilence(now: TimeInterval) -> Event? {
        guard phase == .moving, now - lastTime > config.lostAfter else { return nil }
        return finish(.missed, at: now)
    }

    private mutating func finish(_ event: Event, at time: TimeInterval) -> Event {
        phase = .cooldown
        cooldownEnd = time + config.cooldown
        return event
    }
}
