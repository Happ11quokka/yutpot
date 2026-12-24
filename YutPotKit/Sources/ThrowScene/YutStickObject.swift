import RealityKit
import simd

/// A yut stick: flat on one side, round on the other.
@MainActor
public enum YutStickObject {
    /// Index of the flat side in `ThrownObject.faces`.
    public static let flatFace = 0

    /// Larger than life, which makes the fall slow enough to watch, and thinner than the model,
    /// for the model and the collision shape alike. The model is almost as deep as it is wide:
    /// left like that it rolls onto its side and seldom stops flat side down.
    static let scale = SIMD3<Float>(2.1, 2.1 * 0.72, 2.1)
    /// Moves the balance point towards the round side, in the model's metres. About a millimetre,
    /// so nobody sees it; the more, the more often the flat side ends up on top.
    /// Tuned with `throw-measure` for 0.54.
    static let balance: Float = 0.0012

    /// - Parameters:
    ///   - model: what is seen: life size, in the axes of the model file, as `shape` is.
    ///   - count: how many are thrown at once. Four knock into each other, which already brings the
    ///     flat side up more often, so they keep the balance point of their shape.
    public static func make(_ shape: ObjectShapes.YutStick, model: Entity, thrownWith count: Int = 2) -> ThrownObject {
        let balance = count > 2 ? 0 : balance
        let scaled = Entity()
        scaled.scale = scale
        scaled.addChild(model)
        return ThrownObject(
            model: scaled, hull: shape.collisionPoints.map { $0 * scale },
            faces: [shape.flatNormal, shape.roundNormal],
            mass: 0.1, massShift: shape.roundNormal * balance * scale, friction: 0.45, restitution: 0.35,
            // On edge, so the hand favours neither side.
            heldOrientation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
    }
}
