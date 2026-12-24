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

    public struct Juryeonggu: Decodable, Sendable {
        public struct Face: Decodable, Sendable, Identifiable {
            /// 1 to 14, the number of the inscription. It lies where it did on the original; see `research.md`.
            public let face: Int
            public let normal: SIMD3<Float>
            public let center: SIMD3<Float>
            /// Where the top of the writing points.
            public let up: SIMD3<Float>
            public let hanja: String
            /// How the characters are read in Korean.
            public let reading: String

            public var id: Int { face }
        }

        /// The six squares, then the eight hexagons.
        public let faces: [Face]
        public let collisionPoints: [SIMD3<Float>]
    }

    public let yutStick: YutStick
    public let dice: Dice
    public let juryeonggu: Juryeonggu

    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}
