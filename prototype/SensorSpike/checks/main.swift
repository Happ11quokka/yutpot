// Run: swiftc ../SensorSpike/ThrowDetector.swift main.swift -o /tmp/x && /tmp/x
import Foundation

func toss(hz: Double, drop: Set<Int> = [], cutAt: Double? = nil, residual: Bool = false) -> [MotionSample] {
    var out: [MotionSample] = []
    for i in 0..<Int(4 * hz) {
        let t = Double(i) / hz
        if drop.contains(i) { continue }
        if let cutAt, t > cutAt { break }
        var g = 1.0, w = 0.1
        switch t {
        case 1.0..<1.12: g = 2.4; w = 9          // hand push
        case 1.12..<1.42: g = 0.08; w = 14       // flight
        case 1.42..<1.46: g = 5; w = 10          // impact
        case 1.46..<1.8: g = 1.3; w = 3          // bouncing
        case 2.4..<2.5 where residual: g = 1.9   // leftover reading after landing
        default: break
        }
        out.append(.init(time: t, totalG: g, spin: w, gravity: [0, 0, -1], source: "R"))
    }
    return out
}

func run(_ s: [MotionSample], end: Double = 4) -> (launched: Int, finished: [ThrowResult], lost: [ThrowResult]) {
    var d = ThrowDetector(), r = (launched: 0, finished: [ThrowResult](), lost: [ThrowResult]())
    func take(_ e: ThrowDetector.Event?) {
        switch e {
        case .launched: r.launched += 1
        case .finished(let x): r.finished.append(x)
        case .lost(let x): r.lost.append(x)
        case nil: break
        }
    }
    for x in s { take(d.add(x)) }
    take(d.checkForSilence(now: end))
    return r
}

var failures = 0
func check(_ name: String, _ ok: Bool) { print(ok ? "ok  " : "FAIL", name); if !ok { failures += 1 } }

for hz in [25.0, 50, 100] {
    let r = run(toss(hz: hz))
    check("\(Int(hz)) Hz toss gives one result with free fall", r.finished.count == 1 && r.lost.isEmpty && r.finished[0].sawFreeFall)
}
let noImpact = run(toss(hz: 25, drop: [35, 36]))
check("missing the impact sample still gives one result", noImpact.finished.count == 1)
let cut = run(toss(hz: 25, cutAt: 1.3))
check("stream dying in the air is reported as lost", cut.finished.isEmpty && cut.lost.count == 1)
check("residual reading after landing is not a second throw", run(toss(hz: 50, residual: true)).launched == 1)
let still = (0..<200).map { MotionSample(time: Double($0) / 50, totalG: 1.02, spin: 0.2, gravity: [0, 0, -1], source: "L") }
check("lying still gives nothing", run(still).launched == 0)
let shake = (0..<200).map { i -> MotionSample in
    let t = Double(i) / 50, on = t > 1 && t < 2
    return .init(time: t, totalG: on ? (i % 8 < 4 ? 2.2 : 0.7) : 1, spin: on ? 5 : 0.1, gravity: [0, 0, -1], source: "phone")
}
let sh = run(shake)
check("shaking gives one result without free fall", sh.finished.count == 1 && !sh.finished[0].sawFreeFall)
exit(failures == 0 ? 0 : 1)
