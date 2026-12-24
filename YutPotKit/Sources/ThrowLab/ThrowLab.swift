import Foundation
import RealityKit
import ThrowDetection
import ThrowScene
import YutnoriRules

/// Throws many times without a screen. RealityKit steps its physics at a fixed 60 Hz
/// whatever the frame rate, so these are the same throws the app makes.
@MainActor
public enum ThrowLab {
    /// What was thrown and where it came to rest.
    public struct Report: Sendable {
        public var faces: [[Int]] = []
        public var nudges = 0
        /// How long each throw took to come to rest, shortest first.
        public var times: [Double] = []
        /// Furthest any corner got in the picture, in half screen widths.
        public var reach = SIMD3<Float>(0, .infinity, -.infinity)
    }

    /// - Parameter make: the objects of one throw.
    public static func run(_ input: Throw, throws count: Int, seed: UInt64, tracksReach: Bool = false,
                           make: () -> [ThrownObject]) throws -> Report {
        let step = 1.0 / 60
        var report = Report()
        // Many tables share one simulation, too far apart to touch: far faster than one each.
        let batch = 400, spacing: Float = 12
        for start in stride(from: 0, to: count, by: batch) {
            let renderer = try RealityRenderer()
            let tables = (start..<min(start + batch, count)).map { ThrowTable(random: Seeded(seed &* 1_000_003 &+ UInt64($0))) }
            var waiting = tables
            let world = Entity()
            world.components.set(tables[0].root.components[PhysicsSimulationComponent.self]!)
            renderer.entities.append(world)
            for (i, table) in tables.enumerated() {
                table.root.components.remove(PhysicsSimulationComponent.self)
                table.root.position = [Float(i % 20) * spacing, 0, Float(i / 20) * spacing]
                world.addChild(table.root)
                table.throwObjects(make(), with: input)
            }
            var results: [ObjectIdentifier: [Int]] = [:]
            var time = 0.0
            while !waiting.isEmpty, time < 30 {
                try renderer.update(step)
                time += step
                waiting.removeAll { table in
                    if tracksReach { report.track(table) }
                    guard let faces = table.update(deltaTime: step) else { return false }
                    results[ObjectIdentifier(table)] = faces
                    report.times.append(time)
                    table.root.removeFromParent()
                    return true
                }
            }
            report.nudges += tables.map(\.nudges).reduce(0, +)
            report.faces += tables.compactMap { results[ObjectIdentifier($0)] }
        }
        report.times.sort()
        return report
    }

    /// The shapes the app ships, from the repository.
    public static let shapes = try! ObjectShapes(contentsOf: models.appending(path: "faces.json"))
    public static let models = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../Assets/Models").standardized

    /// Sticks nobody looks at.
    public static func yutSticks(_ count: Int) -> [ThrownObject] {
        (0..<count).map { _ in YutStickObject.make(shapes.yutStick, model: Entity(), thrownWith: count) }
    }

    /// Full yut results of four sticks thrown at once, as for a fortune.
    public static func yutAtOnce(_ input: Throw, tosses: Int, seed: UInt64) throws -> (results: [YutResult], report: Report) {
        let report = try run(input, throws: tosses, seed: seed) { yutSticks(4) }
        return (report.faces.map { faces in
            YutResult(faces.enumerated().map { YutStick(isFlatUp: $1 == YutStickObject.flatFace, isMarked: $0 == 1) })
        }, report)
    }

    /// Full yut results, two sticks at a time as in the game.
    public static func yut(_ input: Throw, tosses: Int, seed: UInt64) throws -> (results: [YutResult], report: Report) {
        let report = try run(input, throws: tosses * 2, seed: seed) { yutSticks(2) }
        var toss = YutToss(), results: [YutResult] = []
        for (i, faces) in report.faces.enumerated() {
            // Only the first pair of the game holds the marked stick.
            toss.add(faces.enumerated().map { j, face in
                YutStick(isFlatUp: face == YutStickObject.flatFace, isMarked: i % 2 == 0 && j == 1)
            })
            if let result = toss.result { results.append(result) }
        }
        return (results, report)
    }

    /// Do (with back-do), gae, geol, yut, mo in percent: the spec's targets.
    public static let targets: [(name: String, results: Set<YutResult>, percent: Double)] = [
        ("do", [.do, .backDo], 21), ("gae", [.gae], 37), ("geol", [.geol], 29), ("yut", [.yut], 8.5), ("mo", [.mo], 4.5),
    ]

    public static func percent(_ wanted: Set<YutResult>, in results: [YutResult]) -> Double {
        100 * Double(results.count { wanted.contains($0) }) / Double(results.count)
    }
}

extension ThrowLab.Report {
    @MainActor fileprivate mutating func track(_ table: ThrowTable) {
        for corner in table.rolling.flatMap({ $0.outline(relativeTo: table.root) }) {
            let p = ThrowView.project(corner)
            reach = [max(reach.x, abs(p.x)), min(reach.y, p.y), max(reach.z, p.y)]
        }
    }
}

/// SplitMix64: repeatable jitter for tests.
public struct Seeded: RandomNumberGenerator {
    private var state: UInt64
    public init(_ seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
