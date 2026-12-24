import RealityKit
import simd
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// A yut stick: flat on one side, round on the other.
@MainActor
public enum YutStickObject {
    /// Index of the flat side in `ThrownObject.faces`.
    public static let flatFace = 0

    /// About twice life size, which makes the fall slow enough to watch.
    public static let length: Float = 0.32
    public static let width: Float = 0.062
    /// How far the round side bulges. This sets how often the flat side ends up on top:
    /// deeper means more often. Tuned with `throw-measure` for 0.54.
    public static let depth: Float = 0.031

    /// - Parameter model: what is seen; it must match `hull`. Defaults to the placeholder.
    public static func make(isMarked: Bool, model: Entity? = nil) -> ThrownObject {
        let section = section()
        let hull = [-length / 2, length / 2].flatMap { x in section.map { SIMD3(x, $0.y, $0.x) } }
        return ThrownObject(
            model: model ?? placeholderModel(section: section, isMarked: isMarked),
            hull: hull, faces: [[0, 1, 0], [0, -1, 0]],
            mass: 0.1, friction: 0.45, restitution: 0.35,
            // On edge, so the hand favours neither side.
            heldOrientation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
    }

    /// Half an ellipse as (z, y), centred on its centroid, flat side up.
    private static func section() -> [SIMD2<Float>] {
        let centroid = 4 * depth / (3 * .pi)
        return (0...24).map { i in
            let a = Float(i) / 24 * .pi
            return [width / 2 * cos(a), centroid - depth * sin(a)]
        }
    }

    // PLACEHOLDER (ticket 06): single-colour basic shapes until the real model exists.
    // The real model must keep the same flat and round sides as `hull`.
    private static func placeholderModel(section: [SIMD2<Float>], isMarked: Bool) -> Entity {
        let model = Entity()
        model.name = "placeholder-yut-stick"
        let round = ModelEntity(mesh: halfCylinder(section: section),
                                materials: [SimpleMaterial(color: .brown, roughness: 0.8, isMetallic: false)])
        let top = section[0].y
        let flat = ModelEntity(mesh: .generateBox(width: length * 0.96, height: 0.002, depth: width * 0.86),
                               materials: [SimpleMaterial(color: .white, roughness: 0.9, isMetallic: false)])
        flat.position.y = top
        model.addChild(round)
        model.addChild(flat)
        if isMarked {
            let mark = ModelEntity(mesh: .generateBox(width: length * 0.12, height: 0.003, depth: width * 0.86),
                                   materials: [SimpleMaterial(color: .red, roughness: 0.9, isMetallic: false)])
            mark.position.y = top
            model.addChild(mark)
        }
        return model
    }

    private static func halfCylinder(section: [SIMD2<Float>]) -> MeshResource {
        var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], indices: [UInt32] = []
        func face(_ corners: [SIMD3<Float>], _ cornerNormals: [SIMD3<Float>]) {
            let base = UInt32(positions.count)
            positions += corners
            normals += cornerNormals
            for i in 1..<UInt32(corners.count - 1) { indices += [base, base + i, base + i + 1] }
        }
        let x = length / 2
        let at = { (p: SIMD2<Float>, x: Float) in SIMD3(x, p.y, p.x) }
        let out = { (p: SIMD2<Float>) -> SIMD3<Float> in
            normalize([0, (p.y - section[0].y) / (depth * depth), p.x / (width * width / 4)])
        }
        for (a, b) in zip(section, section.dropFirst()) {
            face([at(a, -x), at(b, -x), at(b, x), at(a, x)], [out(a), out(b), out(b), out(a)])
        }
        let n = section.count
        face([at(section[0], -x), at(section[0], x), at(section[n - 1], x), at(section[n - 1], -x)],
             Array(repeating: [0, 1, 0], count: 4))
        face(section.map { at($0, x) }, Array(repeating: [1, 0, 0], count: n))
        face(section.reversed().map { at($0, -x) }, Array(repeating: [-1, 0, 0], count: n))

        var descriptor = MeshDescriptor(name: "placeholder-half-cylinder")
        descriptor.positions = MeshBuffer(positions)
        descriptor.normals = MeshBuffer(normals)
        descriptor.primitives = .triangles(indices)
        return try! .generate(from: [descriptor])
    }
}
