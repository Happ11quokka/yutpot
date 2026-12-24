#if DEBUG
import Foundation
import ThrowDetection

/// Feeds a made-up shake through the real detector, for machines without a motion sensor.
/// Launch with `-replayShake 2` to shake twice.
enum ShakeReplay {
    static func runIfAsked(into model: YutThrowModel) async {
        for _ in 0..<UserDefaults.standard.integer(forKey: "replayShake") {
            try? await Task.sleep(for: .seconds(1))
            let start = ProcessInfo.processInfo.systemUptime
            while case let t = ProcessInfo.processInfo.systemUptime - start, t < 1.6 {
                let shaking = t < 0.8
                model.input.receive(MotionSample(time: start + t, totalG: shaking ? (Int(t * 12) % 2 == 0 ? 3 : 0.7) : 1, spin: shaking ? 7 : 0.1))
                try? await Task.sleep(for: .milliseconds(10))
            }
            while model.phase == .rolling { try? await Task.sleep(for: .milliseconds(100)) }
        }
    }
}
#endif
