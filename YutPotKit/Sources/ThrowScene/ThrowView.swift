import RealityKit
import simd

/// The camera, and the part of the picture objects may roll in.
///
/// Picture coordinates are in half screen widths from the centre, y up. The width is
/// fixed, so every iPhone shows the same area and taller ones only add room above and below.
@MainActor
public enum ThrowView {
    static let position: SIMD3<Float> = [0, 3.1, 1.15]
    static let target: SIMD3<Float> = [0, 0, 0]
    static let horizontalFieldOfView: Float = 22

    /// Where thrown objects stay: clear of the result above and the button below,
    /// even on the shortest screen (iPhone SE, 16:9, reaching ±1.78).
    public static let playArea = (x: Float(0.94), bottom: Float(-0.8), top: Float(0.72))

    public static func makeCamera() -> Entity {
        let camera = PerspectiveCamera()
        camera.camera = PerspectiveCameraComponent(
            near: 0.1, far: 20, fieldOfViewInDegrees: horizontalFieldOfView, fieldOfViewOrientation: .horizontal)
        camera.look(at: target, from: position, relativeTo: nil)
        return camera
    }

    private static let basis: (right: SIMD3<Float>, up: SIMD3<Float>, forward: SIMD3<Float>) = {
        let forward = normalize(target - position)
        let right = normalize(cross(forward, [0, 1, 0]))
        return (right, cross(right, forward), forward)
    }()
    private static let halfWidth = tan(horizontalFieldOfView * .pi / 360)

    /// Where a point of the table appears in the picture.
    public static func project(_ point: SIMD3<Float>) -> SIMD2<Float> {
        let v = point - position
        let depth = dot(v, basis.forward) * halfWidth
        return [dot(v, basis.right) / depth, dot(v, basis.up) / depth]
    }

    /// Direction from the camera through a point of the picture.
    static func ray(_ p: SIMD2<Float>) -> SIMD3<Float> {
        normalize(basis.forward + (basis.right * p.x + basis.up * p.y) * halfWidth)
    }

    /// The middle of what the table shows, on the floor.
    public static var floorCentre: SIMD3<Float> { floorPoint([0, (playArea.bottom + playArea.top) / 2]) }

    /// Width and depth of the picture of the mat, which lies round that point.
    public static let matSize: Float = 1.24
    /// Where the straw surely still is, inside the frayed edge.
    static let matRadius: Float = 0.59

    /// How far the floor can be seen on the tallest iPhone, from the top of the picture to the bottom.
    public static var visibleFloor: (near: Float, far: Float) { (floorPoint([0, 2.25]).z, floorPoint([0, -2.25]).z) }

    /// The floor point seen at a point of the picture.
    static func floorPoint(_ p: SIMD2<Float>) -> SIMD3<Float> {
        let direction = ray(p)
        return position - direction * (position.y / direction.y)
    }
}
