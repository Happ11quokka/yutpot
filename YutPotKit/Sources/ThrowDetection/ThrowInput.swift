import Foundation
import Observation

/// The iPhone's own motion sensor.
@MainActor public protocol PhoneSource: AnyObject {
    var isAvailable: Bool { get }
    /// Does nothing if already started.
    func start(_ receive: @escaping @MainActor (MotionSample) -> Void)
    func stop()
}

/// The one place that knows what people throw with. A screen listens to `onEvent` and cannot
/// tell a shake from a toss; everything about AirPods is in `airPods`.
@MainActor @Observable
public final class ThrowInput {
    public enum Kind: String, CaseIterable, Sendable { case shake, airPods }

    public private(set) var kind: Kind
    public let airPods: AirPodsLink
    /// The guide's practice, while the guide is open. It gets the throws instead of the game.
    public private(set) var practice: ThrowPractice?
    public var canShake: Bool { phone.isAvailable }

    @ObservationIgnored public var onEvent: ((ThrowDetector.Event) -> Void)?

    @ObservationIgnored private let phone: any PhoneSource
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> TimeInterval
    @ObservationIgnored private var detector: ThrowDetector
    @ObservationIgnored private var side: AirPodsSide?
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored private var isPaused = false
    @ObservationIgnored private var ticker: Timer?

    private static let key = "throwInput"

    /// - Parameter now: the clock the samples are stamped with, the iPhone's uptime.
    public init(phone: any PhoneSource, airPods: any AirPodsSource, defaults: UserDefaults = .standard,
                now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.phone = phone
        self.airPods = AirPodsLink(source: airPods, now: now)
        self.defaults = defaults
        self.now = now
        let kind = defaults.string(forKey: Self.key).flatMap(Kind.init) ?? .shake
        self.kind = kind
        detector = Self.detector(for: kind)
    }

    public func select(_ kind: Kind) {
        guard kind != self.kind else { return }
        // Whoever waits for this movement to end has to hear that it will not.
        if detector.phase == .moving { send(.missed) }
        stopSource()
        self.kind = kind
        defaults.set(kind.rawValue, forKey: Self.key)
        if practice != nil { beginPractice() }
        startSource()
    }

    /// Call when the screen becomes active, again after every `pause` or `stop`.
    public func start() {
        isPaused = false
        isRunning = true
        startSource()
        guard ticker == nil else { return }
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        // Keeps running while something is being scrolled.
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    /// Call when something covers the app. Throws are ignored, but the AirPods stay connected:
    /// Control Center, where people pick the AirPods again, is one of those things.
    public func pause() {
        isPaused = true
        detector = Self.detector(for: kind)
    }

    /// Call when the app goes to the background.
    public func stop() {
        stopSource()
        ticker?.invalidate()
        ticker = nil
        isRunning = false
    }

    /// Shows the system's question if it was not answered yet. Only call it for a tap.
    public func askForAirPodsPermission() { startAirPods(asking: true) }

    public func beginPractice() {
        if practice == nil, detector.phase == .moving {
            // The game would wait for the end of a movement that now belongs to the guide.
            send(.missed)
            detector = Self.detector(for: kind)
        }
        practice = ThrowPractice()
    }
    public func endPractice() { practice = nil }

    /// Notices silence. Runs by itself after `start`.
    public func tick() {
        if kind == .airPods { airPods.update() }
        if !isPaused, let event = detector.checkForSilence(now: now()) { send(event) }
    }

    /// One reading from whatever is selected.
    public func receive(_ sample: MotionSample) {
        guard !isPaused else { return }
        practice?.receive(sample, airPods: airPods)
        if let event = detector.add(sample) { send(event) }
    }

    private func send(_ event: ThrowDetector.Event) {
        guard let practice else { onEvent?(event); return }
        if kind == .shake || practice.step == .toss { practice.receive(event) }
    }

    private func startSource() {
        detector = Self.detector(for: kind)
        guard isRunning else { return }
        switch kind {
        case .shake: phone.start { [weak self] in self?.receive($0) }
        case .airPods: startAirPods(asking: false)
        }
    }

    private func stopSource() {
        switch kind {
        case .shake: phone.stop()
        case .airPods: airPods.stop()
        }
    }

    private func startAirPods(asking: Bool) {
        guard isRunning, kind == .airPods else { return }
        airPods.start(asking: asking) { [weak self] in self?.receive($0, from: $1) }
    }

    private func receive(_ sample: MotionSample, from side: AirPodsSide?) {
        // Half a fall from one side and half from the other is not a throw.
        if side != self.side {
            self.side = side
            let wasMoving = detector.phase == .moving
            detector = Self.detector(for: kind)
            if wasMoving, !isPaused { send(.missed) }
        }
        receive(sample)
    }

    private static func detector(for kind: Kind) -> ThrowDetector {
        ThrowDetector(config: kind == .shake ? .iPhoneShake : .airPodsToss)
    }
}

/// What has been achieved while the guide is open. Each check is something the sensor showed,
/// never a box somebody ticked. Apart from being connected, a step counts only while it is shown,
/// so taking the AirPods out of the case does not already finish the shaking step.
@MainActor @Observable
public final class ThrowPractice {
    public enum Step: Int, CaseIterable, Sendable { case connect, hold, side, toss }

    /// The step on the screen.
    public var step = Step.connect
    /// Readings kept coming while the AirPods lay still, so out of the ears. An app cannot read
    /// the ear detection setting; this is what turning it off is for.
    public private(set) var heldWhileLying = false
    public private(set) var sideFound = false
    public private(set) var throwCount = 0
    public private(set) var missCount = 0
    public var hasThrown: Bool { throwCount > 0 }
    /// The last try could not be read.
    public private(set) var hasMissed = false
    /// The last try fell too short a way to count.
    public private(set) var wasTooShort = false

    @ObservationIgnored private var lyingSince: TimeInterval?
    @ObservationIgnored private var shakingSince: TimeInterval?
    @ObservationIgnored private var lastTime: TimeInterval = 0

    /// Longer than ear detection takes to let go of them.
    static let lyingTime = 5.0

    func receive(_ sample: MotionSample, airPods: AirPodsLink) {
        defer { lastTime = sample.time }
        // A head is never this still; recordings on a surface are.
        let isLying = step == .hold && sample.spin < 0.05 && abs(sample.totalG - 1) < 0.03
        lyingSince = isLying && sample.time - lastTime < 1 ? lyingSince ?? sample.time : nil
        if let lyingSince, sample.time - lyingSince >= Self.lyingTime, !heldWhileLying { heldWhileLying = true }

        shakingSince = step == .side && airPods.isMoving ? shakingSince ?? sample.time : nil
        if let shakingSince, sample.time - shakingSince >= 0.3, !sideFound { sideFound = true }
    }

    func receive(_ event: ThrowDetector.Event) {
        switch event {
        case .launched: (hasMissed, wasTooShort) = (false, false)
        case .thrown: throwCount += 1
        case .missed: (hasMissed, missCount) = (true, missCount + 1)
        case .tooShort: (hasMissed, wasTooShort) = (false, true)
        }
    }
}
