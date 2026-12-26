import AVFoundation
import Synchronization

/// The app's one audio session, which the game's sound and the hold on the AirPods both want.
///
/// While AirPods are held on to it is theirs. The game opens and closes it from another queue and
/// sometimes late, so whose it is gets decided here, together with the change itself.
///
/// Opening and closing can take seconds. Never call any of this on the main thread, except `isOnHeadphones`.
nonisolated enum SharedAudioSession {
    private static let isTheAirPods = Mutex(false)

    /// Posted after the AirPods got the session or gave it back: whoever was refused can try again.
    static let didChangeHands = Notification.Name("SharedAudioSession.didChangeHands")

    /// Whether the iPhone's sound goes to Bluetooth headphones right now.
    static var isOnHeadphones: Bool {
        AVAudioSession.sharedInstance().currentRoute.outputs.contains { [.bluetoothA2DP, .bluetoothLE, .bluetoothHFP].contains($0.portType) }
    }

    static var isHeldForAirPods: Bool { isTheAirPods.withLock { $0 } }

    /// Not mixable and long-form, so that iOS sees this app as the one using the AirPods. Stops other apps' sound.
    static func holdForAirPods() throws {
        let session = AVAudioSession.sharedInstance()
        try isTheAirPods.withLock {
            $0 = true
            try session.setCategory(.playback, mode: .default, policy: .longFormAudio)
        }
        try session.setActive(true)
        NotificationCenter.default.post(name: didChangeHands, object: nil)
    }

    static func letGoOfAirPods() {
        isTheAirPods.withLock {
            $0 = false
            close()
        }
        NotificationCenter.default.post(name: didChangeHands, object: nil)
    }

    /// The game can be played without sound, so the silent switch silences it and other apps' music goes on.
    /// Returns whether it is open; never while AirPods are held on to, nor during a call.
    static func openForGame() -> Bool {
        let session = AVAudioSession.sharedInstance()
        let isFree = isTheAirPods.withLock {
            if !$0 { try? session.setCategory(.ambient) }
            return !$0
        }
        return isFree && (try? session.setActive(true)) != nil
    }

    static func closeAfterGame() { isTheAirPods.withLock { if !$0 { close() } } }

    private static func close() { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
}
