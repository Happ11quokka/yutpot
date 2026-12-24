import RealityKit
import SwiftUI
import ThrowScene

/// What the sticks fall on: a straw mat on the wooden floor of a hanok, and the light over it.
/// The physics knows only a floor at height 0, which is the top of the mat.
enum ThrowScenery {
    /// Seen for the moment before the pictures are loaded.
    static let floorColor = Color(red: 0.30, green: 0.19, blue: 0.12)

    /// The light at once, and the pictures as soon as they are loaded.
    static func make() -> Entity {
        let scenery = Entity()
        func load(_ part: @escaping () async throws -> Entity) {
            Task { if let part = try? await part() { scenery.addChild(part) } }
        }
        let light = DirectionalLight()
        light.light.intensity = 3400
        // Fitted to the mat: a shadow map for the whole floor is too coarse for a stick lying down.
        light.shadow = DirectionalLightComponent.Shadow(
            shadowProjection: .fixed(zNear: 0.5, zFar: 6, orthographicScale: 1.0), depthBias: 0.3)
        light.look(at: .zero, from: [-1.5, 2, -0.7], relativeTo: nil)
        scenery.addChild(light)

        load {
            let view = ThrowView.visibleFloor
            let depth = view.far - view.near
            // Lower than the mat by the thickness of straw rope, for its shadow.
            let floor = try await plane("floor.jpg", width: depth * 9 / 16, depth: depth)
            floor.position = [0, -0.02, (view.far + view.near) / 2]
            return floor
        }
        load {
            let mat = try await plane("mat.png", width: 1.24, depth: 1.24)
            mat.position = ThrowView.floorCentre
            return mat
        }
        return scenery
    }

    private static func plane(_ picture: String, width: Float, depth: Float) async throws -> ModelEntity {
        let texture = try await TextureResource(contentsOf: Bundle.main.url(forResource: picture, withExtension: nil)!)
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(
            // The pictures are lit already. Darker and a little cooler here, so that the sticks stand out.
            tint: UIColor(red: 0.62, green: 0.64, blue: 0.68, alpha: 1), texture: .init(texture))
        material.opacityThreshold = 0.5
        material.roughness = 1.0
        material.specular = 0.0
        return ModelEntity(mesh: .generatePlane(width: width, depth: depth), materials: [material])
    }
}

/// Yut sticks as they are seen: the physics object at once, its model as soon as it is loaded.
enum YutSticks {
    private static let shape = try! ObjectShapes(contentsOf: Bundle.main.url(forResource: "faces", withExtension: "json")!).yutStick
    private static let plain = load("yut-stick"), marked = load("yut-stick-back")

    private static func load(_ name: String) -> Task<Entity, any Error> {
        Task { try await Entity(contentsOf: Bundle.main.url(forResource: name, withExtension: "usdz")!) }
    }

    static func make(isMarked: Bool) -> ThrownObject {
        let model = Entity()
        let loading = isMarked ? marked : plain
        Task { if let loaded = try? await loading.value { model.addChild(loaded.clone(recursive: true)) } }
        return YutStickObject.make(shape, model: model)
    }
}
