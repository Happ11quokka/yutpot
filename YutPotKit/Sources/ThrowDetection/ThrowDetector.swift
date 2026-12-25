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
/// Something that leaves the hand is thrown when it clearly fell, or when it landed after signs of
/// flight and then lay still. The second way is for tosses that spin: the sensor sits off the middle, so spinning alone
/// keeps its reading above free fall. The first way is for landings between two samples.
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
        /// Signs of flight: one reading this low, or spinning this fast. Picking them up shows both.
        public var flightG = 0.55
        public var flightSpin = 4.2
        /// A knock this strong soon after such a sign is a landing. Recorded pick-ups stayed below 2.3.
        public var landingG = 2.5
        public var landsWithin = 0.6
        /// The first knock after lying still is a hand that grabs them.
        public var minHandling = 0.2
        /// Two of them knock together in the hand as well. What landed then lies stiller than any hand:
        /// recorded hands kept turning at 0.15 and more, recorded pillows at 0.05 and less.
        public var lyingSpin = 0.1
        public var lyingGDelta = 0.05
        public var lyingHold = 0.2
        public var liesWithin = 1.0
        public var stillGDelta = 0.12
        public var stillSpin = 0.6
        public var stillHold = 0.35
        /// New launches are ignored for this long after a result; landing leaves residual readings.
        public var cooldown = 0.7
        /// Until it has lain this calmly for this long, knocks still belong to the last toss.
        public var restSpin = 0.65
        public var restGDelta = 0.18
        public var restHold = 0.42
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
    }

    public let config: Config
    public private(set) var phase = Phase.idle
    private var movement = Throw(peakG: 0, peakSpin: 0)
    private var startTime: TimeInterval = 0
    private var lastTime: TimeInterval = 0
    private var fallingSince: TimeInterval?
    private var lastFlightSign: TimeInterval?
    /// The first sign of flight since they lay still.
    private var handledSince: TimeInterval?
    private var landedAt: TimeInterval?
    /// The hardest readings since they were picked up, known before anyone can tell it was a toss.
    private var handling = Throw(peakG: 0, peakSpin: 0)
    private var lyingSince: TimeInterval?
    /// Has lain still since the last result.
    private var hasRested = true
    private var restingSince: TimeInterval?
    private var smoothSpin = 0.0, smoothGDelta = 0.0
    /// Since when the readings say this movement is over.
    private var endingSince: TimeInterval?
    private var cooldownEnd: TimeInterval = 0

    public init(config: Config) { self.config = config }

    public mutating func add(_ s: MotionSample) -> Event? {
        // Whatever happened during a long gap is unknown, so do not call it a throw.
        if let missed = checkForSilence(now: s.time) { lastTime = s.time; return missed }

        let isFalling = s.totalG < config.freeFallG
        // Two low readings with a hole between them are not one fall.
        if !isFalling || s.time - lastTime > 0.1 { fallingSince = nil }
        if isFalling, fallingSince == nil { fallingSince = s.time }
        if config.requiresFreeFall { noteRest(s) }
        lastTime = s.time

        let isLaunch = if config.requiresFreeFall {
            // The nanosecond absorbs rounding in the sensor's timestamps.
            fallingSince.map { s.time - $0 >= config.minFreeFall - 1e-9 } ?? false || liesAfterLanding(s)
        } else {
            s.totalG > config.launchG || s.spin > config.launchSpin || isFalling
        }

        switch phase {
        case .cooldown:
            // Movement that carries on past the cooldown is still the old one.
            if s.time >= cooldownEnd, !isLaunch { phase = .idle }
            return nil
        case .idle:
            guard isLaunch else { return nil }
            phase = .moving
            startTime = s.time
            endingSince = nil
            movement = landedAt == nil ? Throw(peakG: s.totalG, peakSpin: s.spin) : handling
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

    private mutating func liesAfterLanding(_ s: MotionSample) -> Bool {
        if hasRested, s.totalG >= config.landingG, let sign = lastFlightSign, let start = handledSince,
           s.time - sign <= config.landsWithin, s.time - start >= config.minHandling { landedAt = s.time }
        if s.totalG <= config.flightG || s.spin >= config.flightSpin {
            lastFlightSign = s.time
            if handledSince == nil {
                handledSince = s.time
                handling = Throw(peakG: 0, peakSpin: 0)
            }
        }
        handling.peakG = max(handling.peakG, s.totalG)
        handling.peakSpin = max(handling.peakSpin, s.spin)
        guard s.spin <= config.lyingSpin, abs(s.totalG - 1) <= config.lyingGDelta else { lyingSince = nil; return false }
        let since = lyingSince ?? s.time
        lyingSince = since
        guard let landedAt, since - landedAt <= config.liesWithin else { return false }
        return s.time - since >= config.lyingHold - 1e-9
    }

    private mutating func noteRest(_ s: MotionSample) {
        let weight = 1 - exp(-min(max(s.time - lastTime, 0), 0.25) / 0.08)
        smoothSpin += weight * (s.spin - smoothSpin)
        smoothGDelta += weight * (abs(s.totalG - 1) - smoothGDelta)
        guard smoothSpin <= config.restSpin, smoothGDelta <= config.restGDelta else { restingSince = nil; return }
        let since = restingSince ?? s.time
        restingSince = since
        if s.time - since >= config.restHold { (hasRested, handledSince) = (true, nil) }
    }

    /// Call regularly with the samples' clock, so a stream that went silent is noticed.
    public mutating func checkForSilence(now: TimeInterval) -> Event? {
        guard phase == .moving, now - lastTime > config.lostAfter else { return nil }
        return finish(.missed, at: now)
    }

    private mutating func finish(_ event: Event, at time: TimeInterval) -> Event {
        phase = .cooldown
        (lastFlightSign, landedAt) = (nil, nil)
        (hasRested, restingSince) = (false, nil)
        cooldownEnd = time + config.cooldown
        return event
    }
}
