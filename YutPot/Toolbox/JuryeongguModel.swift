import Foundation
import Observation
import RealityKit
import SwiftUI
import ThrowDetection
import ThrowScene

/// The juryeonggu: one throw, one of fourteen forfeits.
@Observable
final class JuryeongguModel: Thrower {
    typealias Face = ObjectShapes.Juryeonggu.Face

    /// The face that came up last. Nil while it rolls and before the first throw.
    private(set) var face: Face?
    private(set) var recent = RecentResults<Face>()

    @ObservationIgnored private var object: ThrownObject?

    static let faces = ThrownModel.shapes.juryeonggu.faces

    init(input: ThrowInput = .shared) {
        super.init(input: input, table: ThrowTable(bounds: .mat), material: .juryeonggu, place: .juryeonggu)
        // 三盞一去, one of the faces whose writing is upright when it is laid down.
        table.lay([replaceObject()], showing: [3])
    }

    override var title: LocalizedStringResource { JuryeongguText.roll }

    override func throwObjects(with input: Throw) {
        face = nil
        table.throwObjects([replaceObject()], with: input, from: .dice)
    }

    override func landed(showing faces: [Int]) {
        guard let object, let index = faces.first else { return }
        let face = Self.faces[index]
        table.show(object, face: index, top: face.up, scale: 2.4)
        self.face = face
        recent.add(face)
        Usage.shared.log(.juryeongguResult(face: index + 1))
    }

    private func replaceObject() -> ThrownObject {
        object?.entity.removeFromParent()
        let new = Juryeonggu.make()
        object = new
        return new
    }
}

/// The juryeonggu as it is seen: the model, and the old writing on its faces.
enum Juryeonggu {
    private static let model = ThrownModel("juryeonggu") { try await write(on: $0) }

    static func make() -> ThrownObject { JuryeongguObject.make(ThrownModel.shapes.juryeonggu, model: model.copy()) }

    private static func write(on model: Entity) async throws {
        for face in ThrownModel.shapes.juryeonggu.faces {
            guard let picture = Inscription.picture(of: face.hanja).cgImage else { continue }
            var material = PhysicallyBasedMaterial()
            material.baseColor = .init(texture: .init(try await TextureResource(image: picture, options: .init(semantic: .color))))
            material.blending = .transparent(opacity: 1.0)
            material.roughness = 0.9
            material.specular = 0.1
            let writing = ModelEntity(mesh: .generatePlane(width: Inscription.size, height: Inscription.size), materials: [material])
            writing.orientation = simd_quatf(simd_float3x3(cross(face.up, face.normal), face.up, face.normal))
            // A hair above the wood.
            writing.position = face.center + face.normal * 0.0002
            model.addChild(writing)
        }
    }
}

/// The characters of one face, set as on the original: from top to bottom, the right column first.
private enum Inscription {
    /// Width and height in the model's metres. As on the original the writing points to a corner of the squares
    /// and to the narrow side of the hexagons, and this is the most that fits there.
    static let size: Float = 0.017

    static func picture(of text: String) -> UIImage {
        let side: CGFloat = 512, rows = (text.count + 1) / 2
        let cell = side / CGFloat(max(rows, 2)), fontSize = cell * 0.94
        let shadow = NSShadow()
        // Light from above falls on the lower edge of a cut, so the upper one is dark.
        shadow.shadowColor = UIColor.black.withAlphaComponent(0.7)
        shadow.shadowOffset = CGSize(width: 0, height: -5)
        shadow.shadowBlurRadius = 3
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: "HiraMinProN-W6", size: fontSize) ?? .systemFont(ofSize: fontSize, weight: .semibold),
            .foregroundColor: UIColor(red: 0.93, green: 0.84, blue: 0.66, alpha: 1),
            .shadow: shadow,
        ]
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            for (i, character) in text.enumerated() {
                let glyph = NSAttributedString(string: String(character), attributes: attributes), size = glyph.size()
                let (column, row) = i.quotientAndRemainder(dividingBy: rows)
                glyph.draw(at: CGPoint(x: side / 2 + (column == 0 ? cell / 2 : -cell / 2) - size.width / 2,
                                       y: side / 2 + (CGFloat(row) - CGFloat(rows) / 2 + 0.5) * cell - size.height / 2))
            }
        }
    }
}
