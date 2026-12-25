import RealityKit
import SwiftUI
import ThrowScene

/// What the sticks fall on: a straw mat on the wooden floor of a hanok at night, with moonlight
/// through the lattice door and a candle at the far left.
/// The physics knows only a floor at height 0, which is the top of the mat.
enum ThrowScenery {
    /// Seen for the moment before the pictures are loaded.
    static let floorColor = Color(red: 0.09, green: 0.07, blue: 0.06)

    /// The light at once, and the pictures as soon as they are loaded.
    static func make() -> Entity {
        let scenery = Entity()
        func load(_ part: @escaping () async throws -> Entity) {
            Task { if let part = try? await part() { scenery.addChild(part) } }
        }
        let light = DirectionalLight()
        // The moon. Bright enough to read the sticks by.
        light.light.intensity = 3000
        light.light.color = UIColor(red: 0.80, green: 0.87, blue: 1, alpha: 1)
        // Fitted to the mat: a shadow map for the whole floor is too coarse for a stick lying down.
        light.shadow = DirectionalLightComponent.Shadow(
            shadowProjection: .fixed(zNear: 0.5, zFar: 6, orthographicScale: 1.0), depthBias: 0.3)
        light.look(at: .zero, from: [-1.5, 2, -0.7], relativeTo: nil)
        scenery.addChild(light)

        let candle = PointLight()
        candle.light.intensity = 9000
        candle.light.color = UIColor(red: 1, green: 0.66, blue: 0.32, alpha: 1)
        candle.light.attenuationRadius = 3
        candle.position = [-0.55, 0.45, -0.75]
        scenery.addChild(candle)

        load {
            let view = ThrowView.visibleFloor
            let depth = view.far - view.near
            let floor = plane(try await floorPicture.value, brightness: 0.95, width: depth * 9 / 16, depth: depth)
            // Lower than the mat by the thickness of straw rope, for its shadow.
            floor.position = [0, -0.02, (view.far + view.near) / 2]
            return floor
        }
        load {
            let mat = plane(try await matPicture.value, brightness: 0.50, width: ThrowView.matSize, depth: ThrowView.matSize)
            mat.position = ThrowView.floorCentre
            return mat
        }
        return scenery
    }

    /// Call early, so that everything is there when the first match opens.
    static func preload() {
        _ = (floorPicture, matPicture)
        YutSticks.preload()
    }

    private static let floorPicture = picture("floor-night.jpg"), matPicture = picture("mat.png")

    private static func picture(_ name: String) -> Task<TextureResource, any Error> {
        Task { try await TextureResource(contentsOf: Bundle.main.url(forResource: name, withExtension: nil)!) }
    }

    /// - Parameter brightness: below 1, because the pictures are lit already and the sticks have to stand out.
    private static func plane(_ picture: TextureResource, brightness: CGFloat, width: Float, depth: Float) -> ModelEntity {
        var material = PhysicallyBasedMaterial()
        // A little cooler too: the light makes straw and pine more orange than they are.
        let tint = UIColor(red: brightness, green: brightness * 1.05, blue: brightness * 1.18, alpha: 1)
        material.baseColor = .init(tint: tint, texture: .init(picture))
        material.opacityThreshold = 0.5
        material.roughness = 1.0
        material.specular = 0.0
        return ModelEntity(mesh: .generatePlane(width: width, depth: depth), materials: [material])
    }
}

/// Yut sticks as they are seen: the physics object at once, its model as soon as it is loaded.
enum YutSticks {
    private static let plain = ThrownModel("yut-stick"), marked = ThrownModel("yut-stick-back")

    static func preload() { _ = (plain, marked) }

    static func make(isMarked: Bool, thrownWith count: Int = 2) -> ThrownObject {
        YutStickObject.make(ThrownModel.shapes.yutStick, model: (isMarked ? marked : plain).copy(), thrownWith: count)
    }
}

/// A model out of `Assets/Models`, loaded once and copied for every throw.
struct ThrownModel {
    static let shapes = try! ObjectShapes(contentsOf: Bundle.main.url(forResource: "faces", withExtension: "json")!)

    private let loading: Task<Entity, any Error>

    /// - Parameter finish: adds what the model file leaves to the app.
    init(_ name: String, finish: @escaping (Entity) async throws -> Void = { _ in }) {
        loading = Task {
            let model = try await Entity(contentsOf: Bundle.main.url(forResource: name, withExtension: "usdz")!)
            try await finish(model)
            return model
        }
    }

    /// Empty until the model is loaded, which it usually is.
    func copy() -> Entity {
        let model = Entity()
        Task { if let loaded = try? await loading.value { model.addChild(loaded.clone(recursive: true)) } }
        return model
    }
}
