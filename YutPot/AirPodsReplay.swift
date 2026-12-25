#if DEBUG
import Foundation
import ThrowDetection

/// Pretends to be AirPods, for the simulator. Launch with `-fakeAirPods <scenario>`, and
/// `-throwInput airPods` to have them chosen already.
enum AirPodsReplay {
    enum Scenario: String {
        /// Permission not asked yet; given two seconds after "계속". Does what each guide step asks for.
        case new
        /// Already set up: throws every few seconds.
        case tosses
        /// The same from a finger's width above the pillow.
        case shortTosses
        case denied, fitnessOff, notConnected, noData, unsupported
        /// Streams, then a Mac takes them.
        case taken
        /// Disconnects in the middle of the first throw.
        case lost
    }

    static func source() -> FakeAirPods? {
        guard let scenario = UserDefaults.standard.string(forKey: "fakeAirPods").flatMap(Scenario.init) else { return nil }
        let pods = FakeAirPods()
        switch scenario {
        case .new: pods.permission = .notAsked
        case .denied: pods.permission = .denied
        case .fitnessOff: pods.permission = .fitnessTrackingOff
        case .notConnected: pods.hasSoundRoute = false
        default: break
        }
        pods.onStart = { [weak pods] in
            guard let pods else { return }
            Task { await run(scenario, pods) }
        }
        return pods
    }

    private static func run(_ scenario: Scenario, _ pods: FakeAirPods) async {
        if scenario == .new, pods.permission == .notAsked {
            try? await Task.sleep(for: .seconds(2))
            pods.permission = .allowed
        }
        switch scenario {
        case .denied, .fitnessOff, .notConnected, .unsupported: return
        default: try? await Task.sleep(for: .seconds(1))
        }
        pods.send(.connected)
        if scenario == .noData { return }

        let start = ProcessInfo.processInfo.systemUptime
        while pods.isStarted {
            let now = ProcessInfo.processInfo.systemUptime, t = now - start
            if scenario == .taken, t > 3 { pods.hasSoundRoute = false; return }
            let inCycle = t.truncatingRemainder(dividingBy: 5)
            if scenario == .lost, inCycle > 3.2 {
                pods.hasSoundRoute = false
                pods.send(.disconnected)
                return
            }
            let step = ThrowInput.shared.practice?.step
            let (g, spin): (Double, Double) = switch step {
            case .toss where scenario == .shortTosses, nil where scenario == .shortTosses:
                switch inCycle {
                case 2.7..<3: (1.2, 5)
                case 3..<3.05: (0.3, 8)
                case 3.05..<3.12: (4, 10)
                default: (1, 0.02)
                }
            case .connect, .hold: (1, 0.002)
            case .side: inCycle > 1.5 ? (1.6, 9) : (1, 0.1)
            case .toss, nil:
                switch inCycle {
                case 3..<3.3: (0.07, 14)
                case 3.3..<3.35: (7, 20)
                default: (1, 0.1)
                }
            }
            pods.send(.sample(MotionSample(time: now, totalG: g, spin: spin), .right))
            try? await Task.sleep(for: .milliseconds(20))
        }
    }
}
#endif
