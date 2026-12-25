import CoreGraphics
import YutnoriRules

/// Where the 29 stations lie, in a unit square with y down. Says nothing about how they look.
/// The start is at the bottom right and play goes counterclockwise.
enum BoardLayout {
    /// Straight runs of stations, each evenly spaced from its first to its last.
    private static let runs: [[Station]] = [
        [0, 1, 2, 3, 4, 5], [5, 6, 7, 8, 9, 10], [10, 11, 12, 13, 14, 15], [15, 16, 17, 18, 19, 0],
        [5, 20, 21, 22, 23, 24, 15], [10, 25, 26, 22, 27, 28, 0],
    ]
    private static let corners: [Station: CGPoint] = {
        let near = 0.09, far = 0.90
        return [0: CGPoint(x: far, y: far), 5: CGPoint(x: far, y: near), 10: CGPoint(x: near, y: near), 15: CGPoint(x: near, y: far)]
    }()

    static let positions: [Station: CGPoint] = {
        var positions = corners
        for run in runs {
            let from = corners[run.first!]!, to = corners[run.last!]!
            for (i, station) in run.enumerated().dropFirst().dropLast() {
                let share = CGFloat(i) / CGFloat(run.count - 1)
                positions[station] = CGPoint(x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share)
            }
        }
        return positions
    }()

    /// The strokes between neighbouring stations, each from the edge of one ring to the edge of the next.
    struct Line {
        let from, to: CGPoint
        let stations: Set<Station>
    }
    static let lines: [Line] = runs.flatMap { run in
        zip(run, run.dropFirst()).map { a, b in
            let from = positions[a]!, to = positions[b]!, length = hypot(to.x - from.x, to.y - from.y)
            func point(_ distance: CGFloat) -> CGPoint {
                CGPoint(x: from.x + (to.x - from.x) * distance / length, y: from.y + (to.y - from.y) * distance / length)
            }
            return Line(from: point(size(a) / 2), to: point(length - size(b) / 2), stations: [a, b])
        }
    }

    /// Corners and the centre use the larger ring.
    static func isLarge(_ station: Station) -> Bool { corners[station] != nil || station == 22 }

    /// Sizes as a share of the board's width.
    static func size(_ station: Station) -> CGFloat { isLarge(station) ? 0.15 : 0.095 }
    static let piece = 0.135, lineWidth = 0.012
}
