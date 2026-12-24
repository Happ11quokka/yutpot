/// One of the 29 places on the board.
///
/// 0 is the start (참먹이). 1 to 19 follow the outer ring in the direction of play, with
/// corners at 5, 10 and 15. 20, 21 lead from corner 5 to the centre 22, and 23, 24 on to
/// corner 15. 25, 26 lead from corner 10 to the centre, and 27, 28 on to the start.
public struct Station: Hashable, Sendable, ExpressibleByIntegerLiteral {
    public let number: Int

    public init(_ number: Int) {
        precondition((0..<29).contains(number), "the board has 29 stations")
        self.number = number
    }

    public init(integerLiteral value: Int) { self.init(value) }

    public static let start: Station = 0
    public static let all = (0..<29).map { Station($0) }
}

/// Saved as its number alone.
extension Station: Codable {
    public init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer()
        let number = try value.decode(Int.self)
        guard Self.all.indices.contains(number) else {
            throw DecodingError.dataCorruptedError(in: value, debugDescription: "no station \(number)")
        }
        self.init(number)
    }

    public func encode(to encoder: Encoder) throws {
        var value = encoder.singleValueContainer()
        try value.encode(number)
    }
}

/// The stations a piece has walked since it came onto the board; it stands on the last.
/// Remembering them is what lets a back-do retreat the way the piece came.
struct Route: Equatable, Sendable {
    private(set) var stations: [Station]

    init(stations: [Station] = []) { self.stations = stations }

    var station: Station? { stations.last }

    /// The stations walked by going `steps` on, and whether that passes the start.
    func walk(_ steps: Int) -> (path: [Station], finishes: Bool) {
        var path: [Station] = []
        var previous: Station?
        var current = station
        for _ in 0..<steps {
            guard let next = Self.station(after: current, from: previous) else { return (path, true) }
            path.append(next)
            (previous, current) = (current, next)
        }
        return (path, false)
    }

    func extended(by path: [Station]) -> Route { Route(stations: stations + path) }

    /// One step back. From the first station that is the start, as if the piece had gone all round.
    func back() -> Route {
        var route = self
        route.stations.removeLast()
        if route.stations.isEmpty { route.stations = (1...19).map { Station($0) } + [.start] }
        return route
    }

    /// - Parameters:
    ///   - station: Nil for a piece waiting to come on.
    ///   - previous: Where a piece on the move just came from; nil when it had stopped here,
    ///     which is what opens a short cut.
    /// - Returns: Nil beyond the start.
    private static func station(after station: Station?, from previous: Station?) -> Station? {
        guard let station else { return 1 }
        switch station.number {
        case 0: return nil
        case 5 where previous == nil: return 20
        case 10 where previous == nil: return 25
        case 21, 26: return 22
        // The centre: straight on from corner 5, otherwise towards the start.
        case 22: return previous == 21 ? 23 : 27
        case 24: return 15
        case 19, 28: return .start
        default: return Station(station.number + 1)
        }
    }
}
