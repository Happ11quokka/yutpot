import Foundation
import Testing
import ThrowDetection

/// Recordings made on real AirPods (ticket 01), and synthetic ones for what those do not show.
/// There is no real recording of an iPhone shake yet.
@Suite struct ThrowDetectorTests {
    struct Outcome { var launched = 0, thrown: [Throw] = [], missed = 0 }

    private func run(_ samples: [MotionSample], as config: ThrowDetector.Config = .iPhoneShake, until end: Double? = nil) -> Outcome {
        var detector = ThrowDetector(config: config), outcome = Outcome()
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

    // MARK: AirPods, recorded

    private func recording(_ name: String) throws -> [MotionSample] { try Recording.rows(name).map(\.sample) }

    /// Each of these came down hard after falling or spinning. Nobody wrote down which movements were
    /// meant as tosses; grabbing them from the pillow, which knocks too, must not be among them.
    @Test(arguments: [("AirPods-20261225-010947", 0), ("AirPods-20261225-011005", 0), ("AirPods-20261225-011035", 4)])
    func onlyLandingsInARecordingAreThrows(name: String, tosses: Int) throws {
        let samples = try recording(name)
        #expect(samples.count > 400)
        let r = run(samples, as: .airPodsToss)
        #expect(r.launched == tosses && r.thrown.count == tosses && r.missed == 0)
    }

    /// Picked up after 26.8 s, fell from 30.2 s to 30.6 s.
    private func recordedToss(until end: Double) throws -> [MotionSample] {
        let samples = try recording("AirPods-20261225-011035"), start = samples[0].time
        return samples.filter { (26.8..<end).contains($0.time - start) }.map { MotionSample(time: $0.time - start, totalG: $0.totalG, spin: $0.spin) }
    }

    @Test func aRecordedTossIsKnownSoonAfterLandingWithoutWaitingForRest() throws {
        var detector = ThrowDetector(config: .airPodsToss), thrownAt: Double?
        for s in try recordedToss(until: 32) where thrownAt == nil {
            if case .thrown = detector.add(s) { thrownAt = s.time }
        }
        #expect(try (30.5..<30.8).contains(#require(thrownAt)))
    }

    @Test func aRecordedTossCutOffInTheAirIsAMiss() throws {
        let r = run(try recordedToss(until: 30.4), as: .airPodsToss, until: 33)
        #expect(r.launched == 1 && r.thrown.isEmpty && r.missed == 1)
    }

    @Test(arguments: [25.0, 50, 100])
    func aTossOfAirPodsIsOneThrowAtAnyRate(hz: Double) {
        let r = run(samples(hz: hz, toss), as: .airPodsToss)
        #expect(r.launched == 1 && r.thrown.count == 1 && r.missed == 0)
    }

    @Test func shakingAirPodsWithoutLettingGoIsNotAThrow() {
        #expect(run(samples(hz: 50) { shake($0) }, as: .airPodsToss).launched == 0)
    }

    @Test func bouncesAfterLandingAreNotASecondThrow() {
        let r = run(samples(hz: 50) { t in (1.7..<1.85).contains(t) ? (0.1, 9) : toss(t) }, as: .airPodsToss)
        #expect(r.launched == 1 && r.thrown.count == 1)
    }

    /// Tips the hand and lets go at 1 s, a finger's width above the pillow.
    private func drop(_ t: Double, falling: Double, landing: Double = 4) -> (g: Double, spin: Double) {
        switch t {
        case 0.7..<1: (1.2, 5)
        case 1..<1 + falling: (0.3, 8)
        case 1 + falling..<1.04 + falling: (landing, 10)
        default: (1, 0.02)
        }
    }

    @Test func aLowTossIsAThrow() {
        let r = run(samples(hz: 50) { drop($0, falling: 0.03) }, as: .airPodsToss)
        #expect(r.launched == 1 && r.thrown.count == 1 && r.missed == 0)
        #expect(r.thrown.first?.peakG == 4 && r.thrown.first?.peakSpin == 10)
    }

    /// Turning keeps the sensor's reading up, so this never looks like falling.
    @Test func aSpinningTossIsAThrow() {
        let r = run(samples(hz: 50) { t in (1..<1.3).contains(t) ? (0.9, 35) : (1.3..<1.34).contains(t) ? (4, 20) : (1, 0.02) }, as: .airPodsToss)
        #expect(r.launched == 1 && r.thrown.count == 1 && r.missed == 0)
    }

    @Test func pickingUpAndPuttingDownIsNotAThrow() {
        let r = run(samples(hz: 50) { t in (1..<1.6).contains(t) ? (Int(t * 10) % 2 == 0 ? 2.2 : 0.5, 20) : (1, 0.1) }, as: .airPodsToss)
        #expect(r.launched == 0)
        #expect(run(samples(hz: 50) { drop($0, falling: 0.05, landing: 1.8) }, as: .airPodsToss).launched == 0, "nothing landed")
    }

    /// They knock together while being picked up, and are then held as still as a hand can.
    @Test func knockingTogetherInTheHandIsNotAThrow() {
        let r = run(samples(hz: 50, seconds: 8) { t in
            switch t {
            case 1..<2: (Int(t * 25) % 5 == 0 ? 6 : 0.5, 20)
            case 2..<8: (1.01, 0.2)
            default: (1, 0.01)
            }
        }, as: .airPodsToss)
        #expect(r.launched == 0)
    }

    @Test func grabbingThemFromThePillowIsNotAThrow() {
        let r = run(samples(hz: 50) { t in (1..<1.04).contains(t) ? (0.4, 6) : (1.04..<1.08).contains(t) ? (4.2, 7) : (1.08..<2).contains(t) ? (1.2, 5) : (1, 0.1) }, as: .airPodsToss)
        #expect(r.launched == 0)
    }

    @Test func rollingOnAfterALowTossIsNotASecondThrow() {
        let r = run(samples(hz: 50) { t in
            (2.2..<2.3).contains(t) ? (0.9, 9) : (2.3..<2.34).contains(t) ? (3, 9) : t > 1.07 && t < 2.6 ? (1.1, 3) : drop(t, falling: 0.03)
        }, as: .airPodsToss)
        #expect(r.launched == 1 && r.thrown.count == 1)
    }

    @Test func aLowTossAfterARestIsTheNextThrow() {
        let r = run(samples(hz: 50, seconds: 6) { t in drop(t < 3.5 ? t : t - 2.8, falling: 0.03) }, as: .airPodsToss)
        #expect(r.launched == 2 && r.thrown.count == 2)
    }

    // MARK: Any input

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

    @Test(arguments: [ThrowDetector.Config.iPhoneShake, .airPodsToss])
    func missingTheImpactStillGivesOneThrow(config: ThrowDetector.Config) {
        let r = run(samples(hz: 25) { t in (1.38..<1.5).contains(t) ? nil : toss(t) }, as: config)
        #expect(r.thrown.count == 1 && r.missed == 0)
    }

    @Test(arguments: [ThrowDetector.Config.iPhoneShake, .airPodsToss])
    func aStreamThatDiesWhileMovingIsAMiss(config: ThrowDetector.Config) {
        let r = run(samples(hz: 25) { t in t > 1.3 ? nil : toss(t) }, as: config, until: 4)
        #expect(r.thrown.isEmpty && r.missed == 1)
    }

    @Test(arguments: [ThrowDetector.Config.iPhoneShake, .airPodsToss])
    func aStreamThatComesBackTooLateIsAMissAndNotAThrow(config: ThrowDetector.Config) {
        let r = run(samples(hz: 50, seconds: 5) { t in (1.3..<3.5).contains(t) ? nil : toss(t) }, as: config)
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
