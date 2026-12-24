import RealityKit
import simd

/// The juryeonggu, Silla's die with fourteen faces: six squares and eight hexagons.
@MainActor
public enum JuryeongguObject {
    /// Larger than life, so that the writing can almost be read from the camera.
    static let scale: Float = 4
    /// How much shorter than on the model the edges between two hexagons are at each end, in the model's metres.
    ///
    /// With the measured shape a square came up 1.45 times as often as a hexagon, because the squares lie a
    /// little nearer to the middle. This brings the hexagons 0.7 mm nearer too, which nobody can see.
    /// Tuned with `throw-measure` until all fourteen came up equally often.
    static let trim: Float = 0.0012

    /// The faces of the result are those of `shape.faces`, in the same order.
    /// - Parameter model: what is seen: life size, in the axes of the model file, as `shape` is.
    public static func make(_ shape: ObjectShapes.Juryeonggu, model: Entity) -> ThrownObject {
        let scaled = Entity()
        scaled.scale = .init(repeating: scale)
        scaled.addChild(model)
        return ThrownObject(
            model: scaled, hull: shape.collisionPoints.map { trimmed($0) * scale }, faces: shape.faces.map(\.normal),
            // Polished oak, so it slides rather than climbs up the edge of the mat.
            mass: 0.1, friction: 0.25, restitution: 0.6, angularDamping: 0.1, straightness: 0.99,
            heldOrientation: DieObject.cornerAcross)
    }

    /// Every corner lies in the plane of one square: as far out as the square on one axis, a little less
    /// on the second and not at all on the third. The second is what decides how deep the hexagons are cut.
    static func trimmed(_ corner: SIMD3<Float>) -> SIMD3<Float> {
        let far = abs(corner).max()
        var trimmed = corner
        for axis in 0..<3 where abs(corner[axis]) > 0.001 && abs(corner[axis]) < far - 0.001 {
            trimmed[axis] -= corner[axis] < 0 ? -trim : trim
        }
        return trimmed
    }
}
