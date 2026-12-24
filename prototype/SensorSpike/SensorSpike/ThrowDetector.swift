import Foundation

/// One motion reading, independent of CoreMotion so the detector can be checked on a Mac.
struct MotionSample {
    var time: TimeInterval
    /// |gravity + userAcceleration| in g. About 1 at rest, near 0 in free fall.
    var totalG: Double
    /// |rotationRate| in rad/s.
    var spin: Double
    /// Unit gravity vector in the sensor's own frame.
    var gravity: SIMD3<Double>
    /// "L", "R" or "phone".
    var source: String
}

struct ThrowResult {
    var startTime: TimeInterval
    var duration: TimeInterval
    var peakG: Double
    var peakSpin: Double
    var minG: Double
    var sampleCount: Int
    var longestGap: TimeInterval
    /// True when a low-g reading was seen, i.e. it really left the hand.
    var sawFreeFall: Bool
    var sourceChanged: Bool
    var restGravity: SIMD3<Double>
}

/// Launch -> moving -> still. It never relies on seeing the impact: at 25 Hz that
/// peak can fall between two samples.
struct ThrowDetector {
    struct Config {
        var launchG = 1.8
        var launchSpin = 8.0
        var freeFallG = 0.45
        var stillGDelta = 0.12
        var stillSpin = 0.6
        var stillHold = 0.35
        var minDuration = 0.25
        /// Ignore new launches for this long after a result; landing leaves residual readings.
        var cooldown = 0.7
        /// Give up when no rest is found, or the stream has been silent for this long.
        var maxDuration = 6.0
        var lostAfter = 1.5
    }

    enum Phase: String { case idle, moving, cooldown }
    enum Event { case launched, finished(ThrowResult), lost(ThrowResult) }

    var config = Config()
    private(set) var phase = Phase.idle
    private var current: ThrowResult?
    private var stillSince: TimeInterval?
    private var lastTime: TimeInterval?
    private var lastSource: String?
    private var cooldownEnd: TimeInterval = 0

    mutating func add(_ s: MotionSample) -> Event? {
        let gap = lastTime.map { s.time - $0 } ?? 0
        let switched = lastSource != nil && lastSource != s.source
        lastTime = s.time
        lastSource = s.source

        if phase == .cooldown, s.time >= cooldownEnd { phase = .idle }

        switch phase {
        case .cooldown:
            return nil
        case .idle:
            guard s.totalG > config.launchG || s.spin > config.launchSpin || s.totalG < config.freeFallG else { return nil }
            phase = .moving
            stillSince = nil
            current = ThrowResult(startTime: s.time, duration: 0, peakG: s.totalG, peakSpin: s.spin,
                                  minG: s.totalG, sampleCount: 1, longestGap: 0,
                                  sawFreeFall: s.totalG < config.freeFallG, sourceChanged: false,
                                  restGravity: s.gravity)
            return .launched
        case .moving:
            guard var c = current else { phase = .idle; return nil }
            c.duration = s.time - c.startTime
            c.peakG = max(c.peakG, s.totalG)
            c.minG = min(c.minG, s.totalG)
            c.peakSpin = max(c.peakSpin, s.spin)
            c.sampleCount += 1
            c.longestGap = max(c.longestGap, gap)
            c.sawFreeFall = c.sawFreeFall || s.totalG < config.freeFallG
            c.sourceChanged = c.sourceChanged || switched
            c.restGravity = s.gravity
            current = c

            if abs(s.totalG - 1) < config.stillGDelta && s.spin < config.stillSpin {
                let since = stillSince ?? s.time
                stillSince = since
                if s.time - since >= config.stillHold && c.duration >= config.minDuration {
                    return finish(.finished(c), at: s.time)
                }
            } else {
                stillSince = nil
            }
            return c.duration > config.maxDuration ? finish(.lost(c), at: s.time) : nil
        }
    }

    /// Call regularly with the same clock as the samples, so a silent stream is noticed.
    mutating func checkForSilence(now: TimeInterval) -> Event? {
        guard phase == .moving, var c = current, let last = lastTime, now - last > config.lostAfter else { return nil }
        c.longestGap = max(c.longestGap, now - last)
        c.duration = now - c.startTime
        return finish(.lost(c), at: now)
    }

    private mutating func finish(_ e: Event, at t: TimeInterval) -> Event {
        phase = .cooldown
        cooldownEnd = t + config.cooldown
        current = nil
        stillSince = nil
        return e
    }
}
