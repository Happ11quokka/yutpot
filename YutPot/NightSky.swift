import SwiftUI

/// The first screen's picture: mountains and the tiger under the northern sky. It fades into the
/// plain paper below, where the lists lie.
struct NightSky: View {
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .top) {
                NightPaper()
                Image(file: "home-night.jpg").resizable().frame(width: width, height: width)
                    .mask {
                        LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.18),
                                               .init(color: .black, location: 0.82), .init(color: .clear, location: 1)],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    // The mountains begin in the middle of the picture; above them is only sky.
                    .offset(y: width * 0.10)
                BigDipper().frame(width: width * 0.36, height: width * 0.19).offset(x: width * 0.16, y: width * 0.27)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// The seven stars of the Big Dipper where they really stand to each other, seen from the ground.
struct BigDipper: View {
    /// Right ascension and declination in degrees (J2000), from the tip of the bowl to the end of the handle.
    private static let sky: [(ascension: Double, declination: Double)] = [
        (165.93, 61.75), (165.46, 56.38), (178.46, 53.69), (183.86, 57.03), (193.51, 55.96), (200.98, 54.93), (206.89, 49.31),
    ]
    /// The bowl is closed; the handle goes on from its fourth star.
    private static let lines = [(0, 1), (1, 2), (2, 3), (3, 0), (3, 4), (4, 5), (5, 6)]

    /// The same around (0, 0) and one wide.
    static let unit: [CGPoint] = {
        let xs = points.map(\.x), ys = points.map(\.y), width = xs.max()! - xs.min()!
        return points.map { CGPoint(x: ($0.x - (xs.min()! + xs.max()!) / 2) / width, y: ($0.y - (ys.min()! + ys.max()!) / 2) / width) }
    }()

    /// On a flat picture around the middle of the seven, east to the left, in degrees.
    private static let points: [CGPoint] = {
        let middle = (ascension: 186.0 * .pi / 180, declination: 56.0 * .pi / 180)
        return sky.map { star in
            let a = star.ascension * .pi / 180 - middle.ascension, d = star.declination * .pi / 180
            let depth = sin(middle.declination) * sin(d) + cos(middle.declination) * cos(d) * cos(a)
            let x = cos(d) * sin(a) / depth
            let y = (cos(middle.declination) * sin(d) - sin(middle.declination) * cos(d) * cos(a)) / depth
            return CGPoint(x: -x * 180 / .pi, y: -y * 180 / .pi)
        }
    }()

    var body: some View {
        GeometryReader { geometry in
            let points = Self.points(in: geometry.size), star = geometry.size.width * 0.085
            ForEach(Self.lines.indices, id: \.self) { i in
                let a = points[Self.lines[i].0], b = points[Self.lines[i].1]
                GoldLineArt()
                    .frame(width: max(0, hypot(b.x - a.x, b.y - a.y) - star * 0.8), height: 1.5)
                    .rotationEffect(.radians(atan2(b.y - a.y, b.x - a.x)))
                    .position(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                    .opacity(0.6)
            }
            ForEach(points.indices, id: \.self) { Image(file: "star.png").resizable().frame(width: star, height: star).position(points[$0]) }
        }
    }

    /// As large as fits, without changing the shape.
    private static func points(in size: CGSize) -> [CGPoint] {
        let left = points.map(\.x).min()!, right = points.map(\.x).max()!, top = points.map(\.y).min()!, bottom = points.map(\.y).max()!
        let scale = min(size.width / (right - left), size.height / (bottom - top)) * 0.9
        return points.map {
            CGPoint(x: size.width / 2 + ($0.x - (left + right) / 2) * scale, y: size.height / 2 + ($0.y - (top + bottom) / 2) * scale)
        }
    }
}
