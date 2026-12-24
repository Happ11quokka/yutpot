import Foundation
import simd

/// The faces and collision points that belong to the 3D models, read from `Assets/Models/faces.json`.
///
/// They were measured on the models themselves and share their axes, so what is seen and
/// what collides agree about which side is up.
public struct ObjectShapes: Decodable, Sendable {
    public struct YutStick: Decodable, Sendable {
        /// Metres, life size.
        public let size: SIMD3<Float>
        public let flatNormal: SIMD3<Float>
        public let roundNormal: SIMD3<Float>
        public let collisionPoints: [SIMD3<Float>]
    }

    public struct Dice: Decodable, Sendable {
        public struct Face: Decodable, Sendable {
            public let value: Int
            public let normal: SIMD3<Float>
        }

        /// Metres, life size.
        public let size: SIMD3<Float>
        public let faces: [Face]
    }

    public let yutStick: YutStick
    public let dice: Dice

    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}
