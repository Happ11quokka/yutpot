import AVFoundation
import CoreMotion
import OSLog
import ThrowDetection
import UIKit

extension ThrowInput {
    /// The app's one input. Every screen that throws uses this.
    static let shared: ThrowInput = {
        #if DEBUG
        if let pods = AirPodsReplay.source() { return ThrowInput(phone: PhoneMotion(), airPods: pods) }
        #endif
        return ThrowInput(phone: PhoneMotion(), airPods: AirPodsMotion())
    }()
}

private nonisolated let log = Logger(subsystem: "com.donghyun.yutpot", category: "AirPods")

/// The real AirPods. Readings only come while the iPhone's sound goes to them (ticket 01),
/// so this also plays something for as long as it holds them.
final class AirPodsMotion: NSObject, AirPodsSource {
    private let manager = CMHeadphoneMotionManager()
    private let sound = AirPodsHold()
    private var receive: (@MainActor (AirPodsEvent) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
    }

    var permission: AirPodsPermission {
        switch CMHeadphoneMotionManager.authorizationStatus() {
        case .authorized: .allowed
        case .denied: .denied
        case .restricted: .fitnessTrackingOff
        default: .notAsked
        }
    }

    var hasSoundRoute: Bool { sound.isOnHeadphones }

    func start(_ receive: @escaping @MainActor (AirPodsEvent) -> Void) {
        self.receive = receive
        // Nobody touches the screen while throwing AirPods.
        UIApplication.shared.isIdleTimerDisabled = true
        sound.watch()
        manager.startConnectionStatusUpdates()
        startReadings()
    }

    func hold() {
        sound.start { [weak self] in
            // Readings asked for before the sound was there may never begin.
            guard let self, receive != nil else { return }
            manager.stopDeviceMotionUpdates()
            startReadings()
        }
    }

    func letGo() { sound.stop() }

    func restart() {
        log.info("restart, motion available: \(self.manager.isDeviceMotionAvailable), on headphones: \(self.sound.isOnHeadphones)")
        sound.keepPlaying()
        manager.stopDeviceMotionUpdates()
        startReadings()
    }

    func stop() {
        receive = nil
        manager.stopDeviceMotionUpdates()
        manager.stopConnectionStatusUpdates()
        sound.stopWatching()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func startReadings() {
        // `isDeviceMotionAvailable` is only logged: Apple does not say whether it needs connected
        // AirPods, and skipping this call would also skip the question for permission.
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            // Delivered on the main queue, as asked for above.
            MainActor.assumeIsolated {
                if let error { log.error("readings: \(error.localizedDescription)") }
                guard let motion else { return }
                let side: AirPodsSide? = switch motion.sensorLocation {
                case .headphoneLeft: .left
                case .headphoneRight: .right
                default: nil
                }
                self?.receive?(.sample(MotionSample(motion), side))
            }
        }
    }
}

extension AirPodsMotion: CMHeadphoneMotionManagerDelegate {
    nonisolated func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        Task { @MainActor in log.info("connected"); receive?(.connected) }
    }
    nonisolated func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) {
        Task { @MainActor in log.info("disconnected"); receive?(.disconnected) }
    }
}

/// Keeps the iPhone's sound on the AirPods with an almost silent loop.
///
/// It worked in ticket 01's one session; which of its parts are needed was never tested separately.
private final class AirPodsHold {
    private(set) var isOnHeadphones = false
    private var isHolding = false
    /// Opening and closing the audio session waits for the system, sometimes for seconds. The screen must not
    /// wait with it. One after the other, so that the last wish wins.
    private let queue = DispatchQueue(label: "airpods-hold", qos: .userInitiated)
    /// How many times the session is still being opened.
    private var opening = 0
    private var player: AVAudioPlayer?
    private var observers: [any NSObjectProtocol] = []

    /// Follows where the sound goes, without changing it.
    func watch() {
        guard observers.isEmpty else { return }
        observe(AVAudioSession.routeChangeNotification) { hold, _ in hold.readRoute() }
        observe(AVAudioSession.interruptionNotification) { hold, type in
            if type == AVAudioSession.InterruptionType.ended.rawValue, hold.isHolding { hold.play() }
        }
        observe(AVAudioSession.mediaServicesWereResetNotification) { hold, _ in
            hold.player = nil
            hold.keepPlaying()
        }
        readRoute()
    }

    func stopWatching() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        isOnHeadphones = false
    }

    /// - Parameter then: called when the sound is there, or could not be had. Not if it was let go meanwhile.
    func start(then: @escaping @MainActor @Sendable () -> Void) {
        isHolding = true
        play(then: then)
    }

    func stop() {
        isHolding = false
        player?.stop()
        player = nil
        queue.async { SharedAudioSession.letGoOfAirPods() }
    }

    /// Losing the AirPods pauses the loop. Does nothing while it still plays.
    func keepPlaying() { if isHolding, opening == 0, player?.isPlaying != true { play() } else { readRoute() } }

    private func play(then: @escaping @MainActor @Sendable () -> Void = {}) {
        opening += 1
        queue.async { [weak self] in
            do { try SharedAudioSession.holdForAirPods() } catch { log.error("audio: \(error.localizedDescription)") }
            Task { @MainActor in
                guard let self else { return }
                self.opening -= 1
                guard self.isHolding else { return }
                self.playLoop()
                then()
            }
        }
    }

    private func playLoop() {
        do {
            if player == nil {
                player = try AVAudioPlayer(data: Tone.wav(seconds: 1, amplitude: 0.0005))
                player?.numberOfLoops = -1
            }
            player?.play()
        } catch { log.error("audio: \(error.localizedDescription)") }
        readRoute()
    }

    private func readRoute() {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs.map(\.portType)
        isOnHeadphones = SharedAudioSession.isOnHeadphones
        log.info("sound goes to \(outputs.map(\.rawValue).joined(separator: "+"), privacy: .public)")
    }

    private func observe(_ name: Notification.Name, _ act: @escaping @MainActor (AirPodsHold, UInt?) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
            let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            MainActor.assumeIsolated { if let self { act(self, type) } }
        })
    }
}

enum Tone {
    /// 16-bit mono 440 Hz as a WAV file.
    static func wav(seconds: Double, amplitude: Double) -> Data {
        let rate = 44_100, count = Int(Double(rate) * seconds)
        var data = Data("RIFF".utf8)
        func put<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        put(UInt32(36 + count * 2)); data.append(Data("WAVEfmt ".utf8))
        put(UInt32(16)); put(UInt16(1)); put(UInt16(1)); put(UInt32(rate)); put(UInt32(rate * 2)); put(UInt16(2)); put(UInt16(16))
        data.append(Data("data".utf8)); put(UInt32(count * 2))
        for i in 0..<count { put(Int16(sin(Double(i) * 440 * 2 * .pi / Double(rate)) * amplitude * 32_767)) }
        return data
    }
}
