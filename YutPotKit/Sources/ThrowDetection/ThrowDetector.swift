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
/// It never looks for the impact: at 25 Hz that peak can fall between two samples, and
/// recorded landings range from 6 to 15 g.
public struct ThrowDetector: Sendable {
    /// What counts as a throw for one kind of input.
    public struct Config: Sendable {
        /// True for something that leaves the hand. It launches by falling and is done as soon
        /// as it has landed, so picking it up is not a throw and nobody waits for it to lie still.
        /// False for something that stays in the hand: it launches by moving and is done at rest.
        public var requiresFreeFall: Bool

        public var launchG = 1.8
        public var launchSpin = 8.0
        public var freeFallG = 0.45
        /// How long it has to fall. Recorded tosses fell for 180 ms and more, handling for up to 40 ms.
        public var minFreeFall = 0.06
        /// A shorter fall that ends in a knock this strong was a toss too, only too short to count.
        public var shortTossLandingG = 3.0
        public var stillGDelta = 0.12
        public var stillSpin = 0.6
        public var stillHold = 0.35
        /// New launches are ignored for this long after a result; landing leaves residual readings.
        public var cooldown = 0.7
        /// A movement that has not ended by now is a miss.
        public var maxDuration = 6.0
        /// A stream silent for this long while moving is a miss.
        public var lostAfter = 1.5

        public init(requiresFreeFall: Bool) { self.requiresFreeFall = requiresFreeFall }

        /// Starting points from the prototype; not checked against a real recording yet.
        public static let iPhoneShake = Config(requiresFreeFall: false)
        /// Values from ticket 01's recordings.
        public static let airPodsToss = Config(requiresFreeFall: true)
    }

    public enum Phase: Sendable { case idle, moving, cooldown }
    public enum Event: Equatable, Sendable {
        case launched, thrown(Throw), missed
        /// Something fell and landed, but not for long enough to count. No movement began.
        case tooShort
    }

    public let config: Config
    public private(set) var phase = Phase.idle
    private var movement = Throw(peakG: 0, peakSpin: 0)
    private var startTime: TimeInterval = 0
    private var lastTime: TimeInterval = 0
    private var fallingSince: TimeInterval?
    /// When a fall that was too short ended.
    private var shortFallEnd: TimeInterval?
    /// Since when the readings say this movement is over.
    private var endingSince: TimeInterval?
    private var cooldownEnd: TimeInterval = 0

    public init(config: Config) { self.config = config }

    public mutating func add(_ s: MotionSample) -> Event? {
        // Whatever happened during a long gap is unknown, so do not call it a throw.
        if let missed = checkForSilence(now: s.time) { lastTime = s.time; return missed }

        let isFalling = s.totalG < config.freeFallG
        // One low reading alone happens all the time while they are handled.
        if phase == .idle, config.requiresFreeFall, !isFalling, let since = fallingSince, lastTime > since { shortFallEnd = lastTime }
        // Two low readings with a hole between them are not one fall.
        if !isFalling || s.time - lastTime > 0.1 { fallingSince = nil }
        if isFalling, fallingSince == nil { fallingSince = s.time }
        lastTime = s.time

        let isLaunch = if config.requiresFreeFall {
            // The nanosecond absorbs rounding in the sensor's timestamps.
            fallingSince.map { s.time - $0 >= config.minFreeFall - 1e-9 } ?? false
        } else {
            s.totalG > config.launchG || s.spin > config.launchSpin || isFalling
        }

        switch phase {
        case .cooldown:
            // Movement that carries on past the cooldown is still the old one.
            if s.time >= cooldownEnd, !isLaunch { phase = .idle }
            return nil
        case .idle:
            guard isLaunch else {
                guard let end = shortFallEnd, s.time - end < 0.15, s.totalG >= config.shortTossLandingG else { return nil }
                shortFallEnd = nil
                return .tooShort
            }
            phase = .moving
            startTime = s.time
            endingSince = nil
            movement = Throw(peakG: s.totalG, peakSpin: s.spin)
            return .launched
        case .moving:
            movement.peakG = max(movement.peakG, s.totalG)
            movement.peakSpin = max(movement.peakSpin, s.spin)
            let isEnding = config.requiresFreeFall
                ? !isFalling
                : abs(s.totalG - 1) < config.stillGDelta && s.spin < config.stillSpin
            if isEnding {
                let since = endingSince ?? s.time
                endingSince = since
                let hold = config.requiresFreeFall ? config.minFreeFall : config.stillHold
                if s.time - since >= hold - 1e-9 { return finish(.thrown(movement), at: s.time) }
            } else {
                endingSince = nil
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
        shortFallEnd = nil
        cooldownEnd = time + config.cooldown
        return event
    }
}
