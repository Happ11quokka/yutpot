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
        let near = 0.09, far = 0.91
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

    /// The lines between corners, by the stations at their ends.
    static let lines = runs.map { (from: $0.first!, to: $0.last!) }

    /// Corners and the centre use the larger ring.
    static func isLarge(_ station: Station) -> Bool { corners[station] != nil || station == 22 }

    /// Sizes as a share of the board's width.
    static let largeStation = 0.13, smallStation = 0.085, piece = 0.105, lineWidth = 0.008
}
