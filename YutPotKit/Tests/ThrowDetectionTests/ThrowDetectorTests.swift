import Testing
import ThrowDetection

/// Synthetic recordings. Ticket 01 will add real ones from an iPhone and AirPods.
@Suite struct ThrowDetectorTests {
    struct Outcome { var launched = 0, thrown: [Throw] = [], missed = 0 }

    private func run(_ samples: [MotionSample], until end: Double? = nil) -> Outcome {
        var detector = ThrowDetector(), outcome = Outcome()
        func take(_ event: ThrowDetector.Event?) {
            switch event {
            case .launched: outcome.launched += 1
            case .thrown(let t): outcome.thrown.append(t)
            case .missed: outcome.missed += 1
            case nil: break
            }
        }
        for s in samples { take(detector.add(s)) }
        if let end { take(detector.checkForSilence(now: end)) }
        return outcome
    }

    private func samples(hz: Double, seconds: Double = 4, _ at: (Double) -> (g: Double, spin: Double)?) -> [MotionSample] {
        (0..<Int(seconds * hz)).compactMap { i in
            let t = Double(i) / hz
            return at(t).map { MotionSample(time: t, totalG: $0.g, spin: $0.spin) }
        }
    }

    /// Hand push, flight, impact, bouncing, rest.
    private func toss(_ t: Double) -> (g: Double, spin: Double) {
        switch t {
        case 1.0..<1.12: (2.4, 9)
        case 1.12..<1.42: (0.08, 14)
        case 1.42..<1.46: (5, 10)
        case 1.46..<1.8: (1.3, 3)
        default: (1, 0.1)
        }
    }

    private func shake(_ t: Double, from start: Double = 1, strength: Double = 2.4) -> (g: Double, spin: Double) {
        guard t >= start, t < start + 1 else { return (1.02, 0.2) }
        return (Int((t - start) * 12) % 2 == 0 ? strength : 0.7, 5)
    }

    @Test(arguments: [25.0, 50, 100])
    func aTossIsOneThrow(hz: Double) {
        let r = run(samples(hz: hz, toss))
        #expect(r.launched == 1 && r.thrown.count == 1 && r.missed == 0)
    }

    @Test(arguments: [25.0, 50, 100])
    func aShakeIsOneThrow(hz: Double) {
        let r = run(samples(hz: hz) { shake($0) })
        #expect(r.launched == 1 && r.thrown.count == 1 && r.missed == 0)
    }

    @Test func aThrowCarriesHowHardItWas() throws {
        let soft = try #require(run(samples(hz: 100) { shake($0, strength: 2) }).thrown.first)
        let hard = try #require(run(samples(hz: 100) { shake($0, strength: 5) }).thrown.first)
        #expect(soft.peakG < hard.peakG)
        #expect(hard.peakSpin == 5)
    }

    @Test func missingTheImpactStillGivesOneThrow() {
        let r = run(samples(hz: 25) { t in (1.38..<1.5).contains(t) ? nil : toss(t) })
        #expect(r.thrown.count == 1 && r.missed == 0)
    }

    @Test func aStreamThatDiesWhileMovingIsAMiss() {
        let r = run(samples(hz: 25) { t in t > 1.3 ? nil : toss(t) }, until: 4)
        #expect(r.thrown.isEmpty && r.missed == 1)
    }

    @Test func aStreamThatComesBackTooLateIsAMissAndNotAThrow() {
        let r = run(samples(hz: 50, seconds: 5) { t in (1.3..<3.5).contains(t) ? nil : toss(t) })
        #expect(r.thrown.isEmpty && r.missed == 1)
    }

    @Test func aShortGapWhileMovingIsNotAMiss() {
        let r = run(samples(hz: 50) { t in (1.2..<1.6).contains(t) ? nil : toss(t) })
        #expect(r.thrown.count == 1 && r.missed == 0)
    }

    @Test func movementThatNeverStopsIsOneMissUntilItCalmsDown() {
        let r = run(samples(hz: 50, seconds: 11) { t in t > 1 ? (2.5, 6) : (1, 0) })
        #expect(r.launched == 1 && r.missed == 1 && r.thrown.isEmpty)
    }

    @Test func movementLeftOverAfterLandingIsIgnored() {
        let r = run(samples(hz: 50) { t in (2.4..<2.5).contains(t) ? (1.9, 0.1) : toss(t) })
        #expect(r.launched == 1 && r.thrown.count == 1)
    }

    @Test func lyingStillGivesNothing() {
        let r = run(samples(hz: 50) { _ in (1.02, 0.2) }, until: 10)
        #expect(r.launched == 0 && r.missed == 0)
    }

    @Test func walkingWithThePhoneGivesNothing() {
        let r = run(samples(hz: 50) { t in (Int(t * 4) % 2 == 0 ? 1.25 : 0.8, 1.5) })
        #expect(r.launched == 0)
    }

    @Test func aSecondShakeAfterTheFirstIsASecondThrow() {
        let r = run(samples(hz: 100, seconds: 7) { t in t < 3.5 ? shake(t) : shake(t, from: 4) })
        #expect(r.thrown.count == 2 && r.missed == 0)
    }
}
