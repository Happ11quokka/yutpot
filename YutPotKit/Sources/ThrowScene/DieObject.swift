import RealityKit
import simd

/// A six-sided die.
@MainActor
public enum DieObject {
    /// Far larger than life, so that the pips can be read from the camera.
    static let scale: Float = 5.5

    /// The faces of the result are those of `shape.faces`, in the same order.
    /// - Parameter model: what is seen: life size, in the axes of the model file, as `shape` is.
    public static func make(_ shape: ObjectShapes.Dice, model: Entity) -> ThrownObject {
        let size = shape.size * scale
        let scaled = Entity()
        scaled.scale = .init(repeating: scale)
        scaled.addChild(model)
        let ends: [Float] = [-0.5, 0.5]
        return ThrownObject(
            model: scaled, hull: ends.flatMap { x in ends.flatMap { y in ends.map { SIMD3(x, y, $0) * size } } },
            shape: .generateBox(size: size), faces: shape.faces.map(\.normal),
            mass: 0.05, friction: 0.45, restitution: 0.55, angularDamping: 0.1, straightness: 0.99,
            heldOrientation: cornerAcross)
    }

    /// One corner points along the axis of the spin, so that no pair of opposite faces sits on it
    /// and all three pairs take equal turns.
    static let cornerAcross = simd_quatf(from: normalize([1, 1, 1]), to: [1, 0, 0])
}
