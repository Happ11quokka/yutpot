import CoreMotion
import ThrowDetection

/// Turns the iPhone's own motion into samples for `ThrowDetector`. Needs no permission.
final class PhoneMotion: PhoneSource {
    private let manager = CMMotionManager()

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start(_ receive: @escaping @MainActor (MotionSample) -> Void) {
        guard isAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1 / 100
        manager.startDeviceMotionUpdates(to: .main) { motion, _ in
            // Delivered on the main queue, as asked for above.
            MainActor.assumeIsolated {
                guard let motion else { return }
                receive(MotionSample(motion))
            }
        }
    }

    func stop() { manager.stopDeviceMotionUpdates() }
}

extension MotionSample {
    init(_ motion: CMDeviceMotion) {
        let g = motion.gravity, a = motion.userAcceleration, r = motion.rotationRate
        let total = SIMD3(g.x + a.x, g.y + a.y, g.z + a.z), rate = SIMD3(r.x, r.y, r.z)
        self.init(time: motion.timestamp, totalG: (total * total).sum().squareRoot(), spin: (rate * rate).sum().squareRoot())
    }
}
