import Combine
import RealityKit
import ThrowDetection
import simd

/// The throwing floor. Takes one `Throw` and some objects, runs RealityKit's physics
/// and returns the faces they came to rest on. Nothing here picks a result.
///
/// Add `root` to any RealityKit scene and call `update(deltaTime:)` on every scene update.
@MainActor
public final class ThrowTable {
    public let root = Entity()
    public private(set) var rolling: [ThrownObject] = []
    /// How often objects had to be pushed because no face could be read. For measuring.
    public private(set) var nudges = 0

    /// Told of every knock loud enough to notice, at the moment the simulation makes it.
    public var onImpact: ((Impact) -> Void)?

    /// False puts objects where they belong at once instead of gliding there. Throws roll either way.
    public var glides = true

    private var random: any RandomNumberGenerator
    private var stillFor = 0.0
    /// How the rolling objects were thrown and for how long they have been rolling, in case they never lie still.
    private var current: (input: Throw, grip: Grip)?
    private var rollingFor = 0.0
    private var hasPushed = false
    private let floor = Entity()
    private var collisions: [any Cancellable] = []
    private var clock = 0.0
    private var lastImpact: [ObjectIdentifier: Double] = [:]

    private weak var heardScene: Scene?

    static let ceiling: Float = 1.0

    /// Seconds after which whatever still moves is pushed, and after which everything is thrown again.
    /// 99 of 100 throws take less than five.
    private static let patience = (push: 8.0, throwAgain: 14.0)

    /// How far thrown objects may get.
    public enum Bounds: Sendable {
        case picture
        /// The round mat as well, for things small enough to roll off it.
        case mat
    }

    /// How objects lie in the hand, and so how they leave it.
    public enum Grip: Sendable {
        /// Yut sticks, side by side.
        case sticks
        /// Dice and the juryeonggu: up to three abreast, in two rows.
        case dice
    }

    /// - Parameter random: only jitters the starting values. Pass a seeded one to repeat a run.
    public init(bounds: Bounds = .picture, random: any RandomNumberGenerator = SystemRandomNumberGenerator()) {
        self.random = random
        var simulation = PhysicsSimulationComponent()
        simulation.gravity = [0, -9.81, 0]
        root.components.set(simulation)
        addBounds()
        if bounds == .mat { addMatEdge() }
    }

    /// Throws the objects from the near edge. `update` returns their faces, in this order.
    public func throwObjects(_ objects: [ThrownObject], with input: Throw, from grip: Grip = .sticks) {
        rolling = objects
        (stillFor, rollingFor, hasPushed) = (0, 0, false)
        current = (input, grip)
        listenForImpacts()
        let launch = Launch(input)
        if grip == .dice { return throwDice(objects, launch) }
        let middle = Float(objects.count - 1) / 2
        for (i, object) in objects.enumerated() {
            let entity = object.entity
            entity.removeFromParent()
            let tilt = simd_quatf(angle: jitter(0.2), axis: [1, 0, 0]) * simd_quatf(angle: jitter(0.2), axis: [0, 1, 0])
            entity.orientation = tilt * object.heldOrientation
            // They leave the hand side by side and drift apart, so they seldom land in a pile.
            let side = Float(i) - middle
            // More than two have to leave one above the other too, or they knock the spin out of
            // each other, and drift less, or the outer ones hit the walls.
            let isCrowd = objects.count > 2
            entity.position = ThrowView.floorPoint([0, -0.45])
                + [side * 0.12 + jitter(0.03), 0.3 + jitter(0.02) + (isCrowd ? Float(i) * 0.05 : 0), isCrowd ? side * 0.06 - 0.1 : side * 0.09]
            entity.components.set(PhysicsMotionComponent(
                linearVelocity: [side * (isCrowd ? 0.6 : 0.9) + jitter(0.2), launch.up * (1 + jitter(0.1)), -launch.away * (1 - side * 0.2 + jitter(0.15))],
                // Rolling about its length is what turns a stick over; the rest is wobble.
                angularVelocity: [-launch.spin * (1 + jitter(0.25)), jitter(6), jitter(6)]))
            root.addChild(entity)
        }
    }

    private func throwDice(_ dice: [ThrownObject], _ launch: Launch) {
        let columns = min(dice.count, 3), rows = (dice.count + columns - 1) / columns
        for (i, die) in dice.enumerated() {
            let entity = die.entity
            entity.removeFromParent()
            let column = Float(i % columns) - Float(columns - 1) / 2, row = Float(i / columns) - Float(rows - 1) / 2
            entity.orientation = simd_quatf(angle: jitter(0.8), axis: [1, 0, 0]) * simd_quatf(angle: jitter(0.8), axis: [0, 1, 0]) * die.heldOrientation
            entity.position = ThrowView.floorPoint([0, -0.45])
                + [column * 0.2 + jitter(0.01), 0.3 + row * 0.1 + jitter(0.01), row * 0.2 + jitter(0.01)]
            entity.components.set(PhysicsMotionComponent(
                linearVelocity: [column * 0.4 + jitter(0.3), launch.up * (1 + jitter(0.1)), -launch.away * (1 - row * 0.3 + jitter(0.2))],
                angularVelocity: [-launch.spin * (1 + jitter(0.3)), jitter(15), jitter(15)]))
            root.addChild(entity)
        }
    }

    /// Puts objects back where they lay at rest, for going on after an earlier throw.
    /// - Parameters:
    ///   - faces: for each object the face that was up, as `update` returned it.
    ///   - gap: from one object to the next, in picture coordinates.
    public func lay(_ objects: [ThrownObject], showing faces: [Int], gap: Float = 0.4) {
        lay(objects, showing: faces, at: objects.indices.map { [0, (Float($0) - Float(objects.count - 1) / 2) * gap] })
    }

    /// The same, each at its own point of the picture.
    public func lay(_ objects: [ThrownObject], showing faces: [Int], at points: [SIMD2<Float>]) {
        for ((object, face), point) in zip(zip(objects, faces), points) {
            object.lay(on: ThrowView.floorPoint(point), showing: face)
            root.addChild(object.entity)
        }
    }

    /// Returns the face index of each thrown object once, when all of them lie readable.
    public func update(deltaTime: Double) -> [Int]? {
        clock += deltaTime
        guard !rolling.isEmpty else { return nil }
        // The first step after a pause can be as long as the pause.
        rollingFor += min(deltaTime, 0.1)
        // Fallen through the floor, wedged or rocking without end: only another throw gives a fair result.
        if rollingFor > Self.patience.throwAgain, let current {
            throwObjects(rolling, with: current.input, from: current.grip)
            return nil
        }
        guard rolling.allSatisfy(isStill) else {
            stillFor = 0
            if rollingFor > Self.patience.push, !hasPushed {
                hasPushed = true
                nudges += 1
                for object in rolling where !isStill(object) { nudge(object) }
            }
            return nil
        }
        stillFor += deltaTime
        guard stillFor >= 0.2 else { return nil }
        stillFor = 0

        let faces = rolling.map { $0.faceUp(relativeTo: root) }
        if faces.contains(nil) {
            nudges += 1
            for (object, face) in zip(rolling, faces) where face == nil { nudge(object) }
            return nil
        }
        rolling = []
        return faces.map { $0! }
    }

    /// Slides objects at rest out of the play area to the top of the picture, faces unchanged.
    public func setAside(_ objects: [ThrownObject]) {
        for (i, object) in objects.enumerated() {
            let entity = object.entity
            entity.components.remove(PhysicsBodyComponent.self)
            entity.components.remove(PhysicsMotionComponent.self)
            entity.components.remove(CollisionComponent.self)
            var end = entity.transform
            let spot = ThrowView.floorPoint([(Float(i) - Float(objects.count - 1) / 2) * 0.9, 0.8])
            end.translation = [spot.x, end.translation.y, spot.z]
            // Turn about the vertical only, so the same face stays up.
            let along = end.rotation.act([1, 0, 0])
            end.rotation = simd_quatf(angle: atan2(along.z, along.x), axis: [0, 1, 0]) * end.rotation
            move(entity, to: end, duration: 0.35)
        }
    }

    /// Lifts one object at rest off the middle of the mat and turns it to the camera, for reading
    /// what is written on the face that came up.
    /// - Parameter top: where the top of the writing points, in the object's own space.
    public func show(_ object: ThrownObject, face: Int, top: SIMD3<Float>, scale: Float) {
        let entity = object.entity
        entity.components.remove(PhysicsBodyComponent.self)
        entity.components.remove(PhysicsMotionComponent.self)
        entity.components.remove(CollisionComponent.self)
        let spot = ThrowView.floorCentre + [0, 0.3, 0]
        let toCamera = normalize(ThrowView.position - spot)
        let up = normalize(simd_float3(0, 1, 0) - toCamera * toCamera.y)
        let normal = object.faces[face]
        let from = simd_float3x3(cross(top, normal), top, normal), to = simd_float3x3(cross(up, toCamera), up, toCamera)
        move(entity, to: Transform(scale: .init(repeating: scale), rotation: simd_quatf(to * from.transpose), translation: spot), duration: 0.5)
    }

    private func move(_ entity: Entity, to end: Transform, duration: Double) {
        if glides {
            entity.move(to: end, relativeTo: root, duration: duration, timingFunction: .easeInOut)
        } else {
            entity.setTransformMatrix(end.matrix, relativeTo: root)
        }
    }

    private func isStill(_ object: ThrownObject) -> Bool {
        guard let motion = object.entity.components[PhysicsMotionComponent.self] else { return false }
        return length(motion.linearVelocity) < 0.03 && length(motion.angularVelocity) < 0.15
    }

    /// A light hop away from what it lies on, or off the wall, so it falls again.
    private func nudge(_ object: ThrownObject) {
        let position = object.entity.position(relativeTo: root)
        let others = rolling.filter { $0 !== object }.map { position - $0.entity.position(relativeTo: root) }
        var push = others.min { length($0) < length($1) }.flatMap { length($0) < 0.35 ? $0 : nil } ?? -position
        push.y = 0
        push = length(push) > 0.01 ? normalize(push) * 0.5 : [0.5, 0, 0]
        object.entity.components.set(PhysicsMotionComponent(
            linearVelocity: [push.x + jitter(0.2), 1.6, push.z + jitter(0.2)],
            angularVelocity: [14 + jitter(5), jitter(3), jitter(3)]))
    }

    private func jitter(_ range: Float) -> Float { Float.random(in: -range...range, using: &random) }

    // MARK: Impacts

    private func listenForImpacts() {
        // The table can move to another scene when its screen is left and opened again.
        guard onImpact != nil, let scene = root.scene, scene !== heardScene else { return }
        heardScene = scene
        // Began alone would miss a stick that lands on one end and then slaps down flat.
        collisions = [
            scene.subscribe(to: CollisionEvents.Began.self) { [weak self] in self?.collided($0.entityA, $0.entityB, $0.impulse) },
            scene.subscribe(to: CollisionEvents.Updated.self) { [weak self] in self?.collided($0.entityA, $0.entityB, $0.impulse) },
        ]
    }

    private func collided(_ a: Entity, _ b: Entity, _ impulse: Float) {
        guard let object = rolling.first(where: { $0.entity === a }) else { return }
        let kind: Impact.Kind
        if b === floor {
            kind = .floor
        } else if rolling.contains(where: { $0.entity === b }) {
            kind = .object
        } else {
            return // The walls cannot be seen, so they are not heard either.
        }
        // Each pair is reported from both ends and over several steps; one knock is enough.
        let speed = impulse / object.mass
        guard speed > 0.35, clock - (lastImpact[ObjectIdentifier(a)] ?? -1) > 0.05 else { return }
        lastImpact[ObjectIdentifier(a)] = clock
        if kind == .object { lastImpact[ObjectIdentifier(b)] = clock }
        onImpact?(Impact(kind: kind, strength: min(speed / 4, 1)))
    }

    // MARK: Bounds

    /// Invisible walls that follow the edges of the picture, so nothing inside can leave it.
    private func addBounds() {
        let area = ThrowView.playArea
        let corners: [SIMD2<Float>] = [[-area.x, area.bottom], [area.x, area.bottom], [area.x, area.top], [-area.x, area.top]]
        for (a, b) in zip(corners, corners.dropFirst() + corners.prefix(1)) {
            let from = ThrowView.ray(a), to = ThrowView.ray(b)
            var along = normalize(ThrowView.ray((a + b) / 2))
            var normal = normalize(cross(from, to))
            if dot(normal, ThrowView.ray(.zero)) < 0 { normal = -normal }
            // The near wall would lean away from the camera and hold sticks up, so it stands straight.
            if normal.y > 0 { normal = normalize([normal.x, 0, normal.z]); along = [0, -1, 0]; }
            let wall = bound(size: [3, 1, 4])
            wall.orientation = simd_quatf(simd_float3x3(cross(normal, along), normal, along))
            wall.position = ThrowView.floorPoint((a + b) / 2) - normal * 0.5
        }
        bound(floor, size: [4, 1, 4]).position.y = -0.5
        bound(size: [4, 1, 4]).position.y = Self.ceiling + 0.5
    }

    /// A ring of walls just inside the edge of the mat.
    private func addMatEdge() {
        let count = 24, turn = 2 * Float.pi / Float(count), radius = ThrowView.matRadius
        for i in 0..<count {
            let rotation = simd_quatf(angle: Float(i) * turn, axis: [0, 1, 0])
            let wall = bound(size: [2 * (radius + 0.2) * tan(turn / 2), 3, 0.2])
            wall.orientation = rotation
            wall.position = ThrowView.floorCentre + rotation.act([0, 0, radius + 0.1])
        }
    }

    @discardableResult
    private func bound(_ entity: Entity = Entity(), size: SIMD3<Float>) -> Entity {
        let shape = ShapeResource.generateBox(size: size)
        entity.components.set(CollisionComponent(shapes: [shape]))
        entity.components.set(PhysicsBodyComponent(
            shapes: [shape], mass: 0, material: .generate(friction: 0.6, restitution: 0.35), mode: .static))
        root.addChild(entity)
        return entity
    }
}

/// One knock of a rolling object.
public struct Impact: Sendable {
    public enum Kind: Sendable { case floor, object }
    public let kind: Kind
    /// 0 to 1, from the change of speed the simulation gave it.
    public let strength: Float
}

/// Starting speeds for a throw.
///
/// Both ends matter for fairness. Below these minimums a stick does not turn enough to
/// forget how it was held, and the slower it goes the more often it stops flat side down.
/// The maximums keep it on screen. Check any change with `throw-measure`.
struct Launch {
    let up: Float, away: Float, spin: Float

    init(_ input: Throw) {
        func share(_ value: Double, _ low: Double, _ high: Double) -> Float {
            Float(min(max((value - low) / (high - low), 0), 1))
        }
        let strength = share(input.peakG, 1.5, 6), rotation = share(input.peakSpin, 2, 18)
        up = 3.4 + 0.15 * strength
        away = 1.6 + 0.1 * strength
        spin = 40 + rotation
    }
}
