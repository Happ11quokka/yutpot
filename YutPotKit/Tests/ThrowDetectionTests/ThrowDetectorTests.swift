import Foundation
import Testing
import ThrowDetection

/// Recordings made on real AirPods (ticket 01), and synthetic ones for what those do not show.
/// There is no real recording of an iPhone shake yet.
@Suite struct ThrowDetectorTests {
    struct Outcome { var launched = 0, thrown: [Throw] = [], missed = 0, tooShort = 0 }

    private func run(_ samples: [MotionSample], as config: ThrowDetector.Config = .iPhoneShake, until end: Double? = nil) -> Outcome {
        var detector = ThrowDetector(config: config), outcome = Outcome()
        func take(_ event: ThrowDetector.Event?) {
            switch event {
            case .launched: outcome.launched += 1
            case .thrown(let t): outcome.thrown.append(t)
            case .missed: outcome.missed += 1
            case .tooShort: outcome.tooShort += 1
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

    /// The last log holds three clear tosses among a lot of picking up and handling.
    /// The other two hold handling only: nothing falls for as long as 60 ms.
    @Test(arguments: [("AirPods-20261225-010947", 0), ("AirPods-20261225-011005", 0), ("AirPods-20261225-011035", 3)])
    func onlyRealTossesInARecordingAreThrows(name: String, tosses: Int) throws {
        let samples = try recording(name)
        #expect(samples.count > 400)
        let r = run(samples, as: .airPodsToss)
        #expect(r.launched == tosses && r.thrown.count == tosses && r.missed == 0)
        #expect(r.thrown.allSatisfy { $0.peakG > 5 && $0.peakSpin > 30 })
    }

    @Test func aRecordedTossIsKnownSoonAfterLandingWithoutWaitingForRest() throws {
        // Fell from 23.12 s to 23.36 s, came to full rest almost three seconds later.
        let samples = try recording("AirPods-20261225-011035"), start = samples[0].time
        var detector = ThrowDetector(config: .airPodsToss), thrownAt: Double?
        for s in samples where thrownAt == nil {
            if case .thrown = detector.add(s) { thrownAt = s.time - start }
        }
        #expect(try (23.36..<23.6).contains(#require(thrownAt)))
    }

    @Test func aRecordedTossCutOffInTheAirIsAMiss() throws {
        let samples = try recording("AirPods-20261225-011035"), start = samples[0].time
        let r = run(samples.filter { $0.time - start < 23.3 }, as: .airPodsToss, until: start + 26)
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

    /// Lets go at 1 s, a finger's width above the pillow.
    private func drop(_ t: Double, falling: Double, landing: Double = 4) -> (g: Double, spin: Double) {
        switch t {
        case 1..<1 + falling: (0.3, 8)
        case 1 + falling..<1.04 + falling: (landing, 10)
        default: (1, 0.1)
        }
    }

    @Test func aFallTooShortForAThrowIsSaid() {
        let r = run(samples(hz: 50) { drop($0, falling: 0.05) }, as: .airPodsToss)
        #expect(r.tooShort == 1 && r.launched == 0 && r.thrown.isEmpty && r.missed == 0)
    }

    @Test func puttingThemDownIsNotATossThatWasTooShort() {
        #expect(run(samples(hz: 50) { drop($0, falling: 0.05, landing: 1.8) }, as: .airPodsToss).tooShort == 0, "nothing landed")
        #expect(run(samples(hz: 50) { drop($0, falling: 0.01) }, as: .airPodsToss).tooShort == 0, "one low reading is not a fall")
        #expect(run(samples(hz: 50) { shake($0) }, as: .airPodsToss).tooShort == 0)
        #expect(run(samples(hz: 50) { drop($0, falling: 0.05) }, as: .iPhoneShake).tooShort == 0, "a shake does not fall")
    }

    @Test func aRealTossRightAfterAShortOneCounts() {
        let r = run(samples(hz: 50) { t in t < 1.12 ? drop(t, falling: 0.05) : toss(t - 0.1) }, as: .airPodsToss)
        #expect(r.tooShort == 1 && r.thrown.count == 1)
    }

    @Test func aRealTossAndItsBouncesAreNeverTooShort() {
        #expect(run(samples(hz: 50, toss), as: .airPodsToss).tooShort == 0)
        let bouncing = samples(hz: 50) { t in (1.6..<1.65).contains(t) ? (0.2, 9) : (1.65..<1.7).contains(t) ? (5, 9) : toss(t) }
        #expect(run(bouncing, as: .airPodsToss).tooShort == 0)
    }

    /// Two of the three recordings hold handling only, and handling must stay quiet.
    @Test(arguments: [("AirPods-20261225-010947", 0), ("AirPods-20261225-011005", 0), ("AirPods-20261225-011035", 3)])
    func handlingInARecordingIsNotATooShortToss(name: String, short: Int) throws {
        #expect(run(try recording(name), as: .airPodsToss).tooShort == short)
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
