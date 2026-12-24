import RealityKit
import simd

/// A thing that can be thrown and read once it is at rest.
///
/// The hull is both the collision shape and what decides whether the object lies
/// properly; a visible model has to match it.
@MainActor
public final class ThrownObject {
    public let entity: Entity
    /// Outward normals of the faces it can show, in the object's own space.
    /// A result is an index into this array.
    public let faces: [SIMD3<Float>]
    /// How it sits in the hand before a throw.
    let heldOrientation: simd_quatf
    /// The hull's furthest points, enough to tell how far it reaches.
    private let outline: [SIMD3<Float>]
    /// Height of the origin above the floor when each face is straight up.
    private let restHeights: [Float]
    private let thickness: Float
    let mass: Float

    /// - Parameters:
    ///   - massShift: moves the balance point away from that of the shape, in the object's own space.
    ///   - restitution: how much it bounces, 0 to 1.
    public init(model: Entity, hull: [SIMD3<Float>], faces: [SIMD3<Float>], mass: Float,
                massShift: SIMD3<Float> = .zero,
                friction: Float, restitution: Float,
                heldOrientation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)) {
        let ways: [Float] = [-1, 0, 1]
        outline = ways.flatMap { x in ways.flatMap { y in ways.map { z in
            let way = SIMD3(x, y, z)
            return hull.max { dot($0, way) < dot($1, way) }!
        } } }
        self.mass = mass
        self.faces = faces.map { normalize($0) }
        self.heldOrientation = heldOrientation
        restHeights = self.faces.map { up in -hull.map { dot($0, up) }.min()! }
        thickness = zip(self.faces, restHeights).map { up, rest in hull.map { dot($0, up) }.max()! + rest }.min()!

        let shape = ShapeResource.generateConvex(from: hull)
        entity = Entity()
        entity.addChild(model)
        entity.components.set(CollisionComponent(shapes: [shape]))
        var properties = PhysicsMassProperties(shape: shape, mass: mass)
        properties.centerOfMass.position += massShift
        var body = PhysicsBodyComponent(
            massProperties: properties,
            material: .generate(friction: friction, restitution: restitution), mode: .dynamic)
        // Stands in for rolling friction, which the engine lacks: without it a round side rocks for seconds.
        body.angularDamping = 1.2
        body.isContinuousCollisionDetectionEnabled = true
        entity.components.set(body)
    }

    /// The face that is up, or nil when it stands on an edge, leans, or lies on another object.
    func faceUp(relativeTo floor: Entity) -> Int? {
        let transform = entity.transformMatrix(relativeTo: floor)
        let up = SIMD3<Float>(0, 1, 0)
        let alignment = faces.map { dot((transform * SIMD4($0, 0)).xyz, up) }
        guard let best = alignment.indices.max(by: { alignment[$0] < alignment[$1] }),
              alignment[best] > 0.93,
              abs(transform.columns.3.y - restHeights[best]) < thickness * 0.3 else { return nil }
        return best
    }

    /// Lies flat on the floor at `spot` with a face straight up.
    func lay(on spot: SIMD3<Float>, showing face: Int) {
        // About the length, so that sticks keep lying across the picture.
        let up = faces[face]
        entity.orientation = up.y < -0.99 ? simd_quatf(angle: .pi, axis: [1, 0, 0]) : simd_quatf(from: up, to: [0, 1, 0])
        entity.position = spot + [0, restHeights[face], 0]
    }

    /// The furthest points in the table's space, to check what is on screen.
    public func outline(relativeTo root: Entity) -> [SIMD3<Float>] {
        let transform = entity.transformMatrix(relativeTo: root)
        return outline.map { (transform * SIMD4($0, 1)).xyz }
    }
}

extension SIMD4<Float> {
    var xyz: SIMD3<Float> { SIMD3(x, y, z) }
}
