import AVFoundation
import CoreHaptics

/// Plays sound effects while the app may be holding on to AirPods.
///
/// Normally they come out of the AirPods, which are lying on a pillow. Which of the other routes
/// reaches the iPhone's speaker without stopping the readings is not known yet; ticket 07 lists
/// what to try. Then set `route` to the winner and drop the rest.
final class EffectPlayer {
    enum Route: String, CaseIterable {
        /// With the app's own audio session, so out of the AirPods. Known not to disturb them.
        case session
        /// Core Haptics without the app's session: "audio behaves like UIKit, without syncing to a specific session".
        case haptics
        /// A system sound: at most 30 seconds, and it obeys the silent switch.
        case system
        // Not here: overrideOutputAudioPort(.speaker). It moves the whole route off the AirPods,
        // which is exactly when readings stopped in ticket 01, and it needs a recording session.
    }

    var route = Route.session

    private var player: AVAudioPlayer?
    private var engine: CHHapticEngine?
    private var systemSounds: [URL: SystemSoundID] = [:]

    func play(_ url: URL) throws {
        switch route {
        case .session:
            player = try AVAudioPlayer(contentsOf: url)
            player?.play()
        case .haptics:
            let engine = try engine ?? CHHapticEngine(audioSession: nil)
            self.engine = engine
            try engine.start()
            let sound = try CHHapticEvent(audioResourceID: engine.registerAudioResource(url), parameters: [], relativeTime: 0)
            try engine.makePlayer(with: CHHapticPattern(events: [sound], parameters: [])).start(atTime: CHHapticTimeImmediate)
        case .system:
            var id = systemSounds[url] ?? 0
            if id == 0 {
                AudioServicesCreateSystemSoundID(url as CFURL, &id)
                systemSounds[url] = id
            }
            AudioServicesPlaySystemSound(id)
        }
    }
}
