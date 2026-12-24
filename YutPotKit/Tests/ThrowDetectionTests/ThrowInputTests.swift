import Foundation
import Testing
@testable import ThrowDetection

@MainActor @Suite struct ThrowInputTests {
    private final class FakePhone: PhoneSource {
        let isAvailable = true
        var receive: (@MainActor (MotionSample) -> Void)?
        func start(_ receive: @escaping @MainActor (MotionSample) -> Void) { self.receive = receive }
        func stop() { receive = nil }
    }
    /// Leaves no files behind.
    private final class MemoryDefaults: UserDefaults {
        private var values: [String: Any] = [:]
        override func set(_ value: Any?, forKey key: String) { values[key] = value }
        override func string(forKey key: String) -> String? { values[key] as? String }
    }
    private final class Clock { var time = 100.0 }

    private let phone = FakePhone(), clock = Clock(), pods: FakeAirPods, input: ThrowInput
    private let defaults = MemoryDefaults()

    init() {
        let clock = clock, pods = FakeAirPods()
        self.pods = pods
        input = ThrowInput(phone: phone, airPods: pods, defaults: defaults, now: { clock.time })
    }

    private var status: AirPodsLink.Status { input.airPods.status }

    private func useAirPods(connected: Bool = true) {
        input.select(.airPods)
        input.start()
        if connected { pods.send(.connected) }
    }

    /// Lets time pass, with readings if there is something to read.
    private func pass(_ seconds: Double, _ side: AirPodsSide? = .right, _ at: ((Double) -> (g: Double, spin: Double))? = nil) {
        for i in 1...Int((seconds * 50).rounded()) {
            clock.time += 0.02
            if let (g, spin) = at?(Double(i) * 0.02) {
                pods.send(.sample(MotionSample(time: clock.time, totalG: g, spin: spin), side))
            }
            if i % 5 == 0 { input.tick() }
        }
    }

    private let still = { @Sendable (_: Double) in (g: 1.0, spin: 0.002) }
    private let handled = { @Sendable (t: Double) in (g: 1 + 0.3 * sin(t * 9), spin: 1.5) }
    private let shaken = { @Sendable (_: Double) in (g: 1.6, spin: 9.0) }
    /// Lies, is thrown at 0.3 s, lands at 0.6 s.
    private let tossed = { @Sendable (t: Double) in
        switch t {
        case ..<0.3: (g: 1.0, spin: 0.1)
        case ..<0.6: (g: 0.07, spin: 14.0)
        case ..<0.64: (g: 7.0, spin: 20.0)
        default: (g: 1.0, spin: 0.2)
        }
    }

    // MARK: Choosing

    @Test func nothingTouchesTheAirPodsUntilTheyAreChosenAndPermissionIsAskedFor() {
        pods.permission = .notAsked
        input.start()
        pass(5)
        #expect(input.kind == .shake && !pods.isStarted)
        input.select(.airPods)
        pass(5)
        #expect(!pods.isStarted && status == .permissionNotAsked && pods.restarts == 0)

        input.askForAirPodsPermission()
        #expect(pods.isStarted && status == .permissionNotAsked)
        pods.permission = .allowed
        input.tick()
        #expect(status == .waiting)
    }

    @Test func theChoiceIsRememberedAndRelaunchingDoesNotAsk() {
        input.select(.airPods)
        let pods = FakeAirPods(permission: .notAsked)
        let next = ThrowInput(phone: phone, airPods: pods, defaults: defaults)
        next.start()
        #expect(next.kind == .airPods && !pods.isStarted)
    }

    @Test func onlyTheChosenInputThrows() {
        var events: [ThrowDetector.Event] = []
        input.onEvent = { events.append($0) }
        useAirPods()
        #expect(phone.receive == nil)
        pass(1.5, .right, tossed)
        guard events.count == 2, events[0] == .launched, case .thrown(let t) = events[1] else {
            Issue.record("expected one throw, got \(events)"); return
        }
        #expect(t.peakG == 7 && t.peakSpin == 20)

        input.select(.shake)
        #expect(!pods.isStarted && phone.receive != nil)
    }

    // MARK: What is wrong

    @Test(arguments: [(AirPodsPermission.denied, AirPodsLink.Status.permissionDenied), (.fitnessTrackingOff, .fitnessTrackingOff)])
    func withoutPermissionItSaysWhy(permission: AirPodsPermission, expected: AirPodsLink.Status) {
        pods.permission = permission
        useAirPods()
        pass(5)
        #expect(status == expected && !pods.isStarted)
    }

    @Test func aRefusalAtTheSystemQuestionShows() {
        pods.permission = .notAsked
        useAirPods(connected: false)
        input.askForAirPodsPermission()
        pods.permission = .denied
        pass(0.2)
        #expect(status == .permissionDenied && !pods.isStarted)
        // Allowed later in Settings, then back to the app.
        pods.permission = .allowed
        input.start()
        #expect(pods.isStarted && status == .waiting)
    }

    @Test func nothingConnected() {
        pods.hasSoundRoute = false
        useAirPods(connected: false)
        #expect(status == .waiting)
        pass(2.5)
        #expect(status == .notConnected)
        pods.hasSoundRoute = true
        pods.send(.connected)
        #expect(status == .waiting)
        pass(0.1, .left, still)
        #expect(status == .streaming(.left) && input.airPods.isConnected)
    }

    @Test func headphonesWithoutAMotionSensor() {
        useAirPods(connected: false)
        pass(2.5)
        #expect(status == .unsupportedHeadphones)
    }

    @Test func connectedWithoutDataIsNoticedAndRetried() {
        useAirPods()
        pass(1)
        #expect(status == .waiting && pods.restarts == 0)
        pass(9)
        #expect(status == .noData && pods.restarts == 3)
        pass(0.1, .right, still)
        #expect(status == .streaming(.right))
    }

    @Test func aStreamThatRunsIsNotRestarted() {
        useAirPods()
        pass(20, .right, still)
        #expect(pods.restarts == 0)
    }

    /// Ticket 01: the sound moved to the iPhone's speaker, readings stopped, and a Mac had them.
    @Test func anotherDeviceTakingThemIsNoticedAndSoIsTheirReturn() {
        useAirPods()
        pass(1, .right, still)
        pods.hasSoundRoute = false
        pass(2.2)
        #expect(status == .takenByOtherDevice)
        pods.hasSoundRoute = true
        pass(0.1, .right, still)
        #expect(status == .streaming(.right))
    }

    @Test func readingsCountMoreThanTheRoute() {
        pods.hasSoundRoute = false
        useAirPods()
        pass(5, .right, still)
        #expect(status == .streaming(.right))
    }

    @Test func aDisconnectShowsAtOnce() {
        useAirPods()
        pass(1, .right, still)
        pods.hasSoundRoute = false
        pods.send(.disconnected)
        #expect(status == .disconnected && !input.airPods.isConnected)
    }

    @Test func theSideFollowsTheReadings() {
        useAirPods()
        pass(0.5, .right, still)
        #expect(input.airPods.side == .right)
        pass(0.5, .left, still)
        #expect(input.airPods.side == .left)
        pass(0.5, nil, still)
        #expect(status == .streaming(nil))
    }

    // MARK: Other apps' sound

    /// Holding the sound stops the music of other apps, so it is not done for nothing.
    @Test func theSoundIsHeldOnlyWhileTheAirPodsAreInUse() {
        pods.hasSoundRoute = false
        pods.permission = .notAsked
        useAirPods(connected: false)
        input.askForAirPodsPermission()
        pass(0.5)
        #expect(!pods.isHeld, "nobody has allowed it yet")
        pods.permission = .allowed
        pass(5)
        #expect(status == .notConnected && !pods.isHeld)

        pods.send(.connected)
        #expect(pods.isHeld && input.airPods.isHeld, "readings need the sound")
        pods.hasSoundRoute = true
        pass(1, .right, still)
        #expect(pods.isHeld)
        // Out of range for a moment is no reason to start other music.
        pods.send(.disconnected)
        #expect(pods.isHeld)
        pass(3)
        #expect(!pods.isHeld && !input.airPods.isHeld)
        pods.send(.connected)
        #expect(pods.isHeld)
        input.stop()
        #expect(!pods.isHeld && !input.airPods.isHeld)
    }

    @Test(arguments: [AirPodsPermission.denied, .fitnessTrackingOff, .notAsked])
    func theSoundIsNotHeldWithoutPermission(permission: AirPodsPermission) {
        pods.permission = permission
        useAirPods()
        input.askForAirPodsPermission()
        pass(5)
        #expect(!pods.isHeld)
    }

    @Test func otherHeadphonesDoNotKeepTheSound() {
        useAirPods(connected: false)
        pass(5)
        #expect(status == .unsupportedHeadphones && !pods.isHeld)
        pass(5)
        #expect(status == .unsupportedHeadphones && !pods.isHeld)
    }

    /// Holding on is what brings them back.
    @Test func theSoundStaysHeldWhileAnotherDeviceHasThem() {
        useAirPods()
        pass(1, .right, still)
        pods.hasSoundRoute = false
        pass(5)
        #expect(status == .takenByOtherDevice && pods.isHeld)
    }

    // MARK: Lost while throwing

    @Test func losingThemInTheAirIsOneMissAndShakingTakesOver() {
        var events: [ThrowDetector.Event] = []
        input.onEvent = { events.append($0) }
        useAirPods()
        pass(0.5, .right, tossed)
        #expect(events == [.launched])
        pods.hasSoundRoute = false
        pods.send(.disconnected)
        pass(3)
        #expect(events == [.launched, .missed] && status == .disconnected)

        input.select(.shake)
        #expect(events.count == 2)
        events = []
        for i in 0..<200 {
            clock.time += 0.01
            phone.receive?(MotionSample(time: clock.time, totalG: i < 80 ? 2.5 : 1, spin: i < 80 ? 6 : 0.1))
        }
        #expect(events.count == 2 && events.first == .launched && events.last != .missed)
    }

    @Test func switchingInTheMiddleOfAThrowEndsIt() {
        var events: [ThrowDetector.Event] = []
        input.onEvent = { events.append($0) }
        useAirPods()
        pass(0.5, .right, tossed)
        input.select(.shake)
        #expect(events == [.launched, .missed])
    }

    @Test func aChangeOfSideInTheAirIsAMiss() {
        var events: [ThrowDetector.Event] = []
        input.onEvent = { events.append($0) }
        useAirPods()
        pass(0.5, .right, tossed)
        pass(1, .left, still)
        #expect(events == [.launched, .missed])
    }

    @Test func whileCoveredNothingIsThrownButTheAirPodsStay() {
        var events: [ThrowDetector.Event] = []
        input.onEvent = { events.append($0) }
        useAirPods()
        input.pause()
        pass(1.5, .right, tossed)
        #expect(events.isEmpty && pods.isStarted && input.airPods.isStreaming)
        input.start()
        pass(1.5, .right, tossed)
        #expect(events.count == 2)
        input.stop()
        #expect(!pods.isStarted)
    }

    // MARK: The guide

    @Test func theGuideChecksEachStepBySensorAndKeepsThrowsFromTheGame() throws {
        var events: [ThrowDetector.Event] = []
        input.onEvent = { events.append($0) }
        input.beginPractice()
        useAirPods()
        let practice = try #require(input.practice)

        practice.step = .hold
        pass(3, .right, still)
        pass(1, .right, handled)
        pass(4, .right, still)
        #expect(!practice.heldWhileLying, "it has to lie still without a break")
        pass(1.5, .right, still)
        #expect(practice.heldWhileLying)

        #expect(!practice.sideFound)
        practice.step = .side
        pass(1, .right, handled)
        #expect(!practice.sideFound)
        pass(0.5, .right, shaken)
        #expect(practice.sideFound && input.airPods.isMoving)
        pass(0.5, .right, still)
        #expect(!input.airPods.isMoving)

        pass(1.5, .right, tossed)
        #expect(!practice.hasThrown, "a toss counts only in the last step")
        practice.step = .toss
        pass(1.5, .right, tossed)
        #expect(practice.hasThrown && events.isEmpty)

        input.endPractice()
        pass(1.5, .right, tossed)
        #expect(events.count == 2)
    }

    @Test func openingTheGuideInTheMiddleOfAMovementEndsItForTheGame() {
        var events: [ThrowDetector.Event] = []
        input.onEvent = { events.append($0) }
        useAirPods()
        pass(0.5, .right, tossed)
        #expect(events == [.launched])
        input.beginPractice()
        #expect(events == [.launched, .missed])
        pass(1.5, .right, still)
        #expect(events.count == 2 && input.practice?.throwCount == 0, "the rest of it is nobody's throw")
        input.endPractice()
        pass(1.5, .right, tossed)
        #expect(events.count == 4)
    }

    @Test func aTossInTheGuideThatWasTooShortIsSaidUntilTheNextOne() throws {
        input.beginPractice()
        useAirPods()
        let practice = try #require(input.practice)
        practice.step = .toss
        pass(1, .right) { t in t > 0.29 && t < 0.35 ? (g: 0.3, spin: 8) : t > 0.35 && t < 0.4 ? (g: 4, spin: 8) : (g: 1, spin: 0.1) }
        #expect(practice.wasTooShort && !practice.hasThrown && !practice.hasMissed)
        pass(1.5, .right, tossed)
        #expect(!practice.wasTooShort && practice.hasThrown)
    }

    @Test func wornAirPodsDoNotFinishTheHoldStep() throws {
        input.beginPractice()
        useAirPods()
        let practice = try #require(input.practice)
        practice.step = .hold
        pass(20, .right) { (g: 1 + 0.01 * sin($0 * 7), spin: 0.06 + 0.05 * sin($0 * 5)) }
        #expect(!practice.heldWhileLying)
    }

    @Test func aGapWhileLyingStartsTheHoldStepOver() throws {
        input.beginPractice()
        useAirPods()
        let practice = try #require(input.practice)
        practice.step = .hold
        pass(4, .right, still)
        pass(3)
        pass(4, .right, still)
        #expect(!practice.heldWhileLying)
    }

    @Test func missingTheTossInTheGuideIsSaid() throws {
        input.beginPractice()
        useAirPods()
        let practice = try #require(input.practice)
        practice.step = .toss
        pass(0.5, .right, tossed)
        pass(3)
        #expect(practice.hasMissed && !practice.hasThrown)
    }

    /// Ticket 01's recordings through the whole input, including the clock and the side column.
    @Test(arguments: [("AirPods-20261225-010947", 0), ("AirPods-20261225-011005", 0), ("AirPods-20261225-011035", 3)])
    func recordingsGiveOnlyTheRealTosses(name: String, tosses: Int) throws {
        var thrown = 0, missed = 0, longestSilence = 0.0
        input.onEvent = { if case .thrown = $0 { thrown += 1 } else if $0 == .missed { missed += 1 } }
        useAirPods()
        for row in try Recording.rows(name) {
            longestSilence = max(longestSilence, clock.time > 1000 ? row.arrival - clock.time : 0)
            clock.time = row.arrival
            pods.send(.sample(row.sample, row.side))
            input.tick()
            #expect(input.airPods.status == .streaming(.right))
        }
        #expect(thrown == tosses && missed == 0 && pods.restarts <= 1)
        #expect(longestSilence < AirPodsLink.silence / 2)
    }
}
