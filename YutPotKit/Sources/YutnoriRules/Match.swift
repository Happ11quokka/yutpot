/// A piece, by its side and its number within the side.
public struct PieceID: Hashable, Sendable {
    public let side: Int
    public let number: Int

    public init(side: Int, number: Int) {
        self.side = side
        self.number = number
    }
}

/// One match of yutnori. Results go in with `record`, one of `legalMoves` with `play`.
///
/// A plain value: it knows no screen, sensor or random number, and copying it is enough
/// to look ahead.
public struct Match: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case throwing, moving, over(winner: Int)
    }

    /// One way to use one result.
    public struct Move: Equatable, Sendable {
        public let result: YutResult
        /// Nil for a piece coming onto the board.
        public let from: Station?
        /// Everything that moves: a whole stack, or one waiting piece.
        public let pieces: [PieceID]
        /// The stations walked, in order. A move that finishes passes the start, so it does
        /// not end on the last of these, and has none if it began on the start.
        public let path: [Station]
        /// Opposing pieces sent back to wait.
        public let captured: [PieceID]
        public var finishes: Bool { route == nil }

        let route: Route?
    }

    fileprivate enum Place: Equatable, Sendable {
        case waiting, onBoard(Route), finished

        var station: Station? {
            if case .onBoard(let route) = self { route.station } else { nil }
        }
    }

    /// By side, then by piece number.
    private var places: [[Place]]
    /// Whose turn it is.
    public private(set) var side = 0
    /// Results thrown this turn and not used yet.
    public private(set) var unused: [YutResult] = []
    /// Throws this side still has to make before it moves on.
    public private(set) var throwsOwed = 1
    private var winner: Int?
    /// When false, a back-do counts as a do.
    public let usesBackDo: Bool

    public static let sideCounts = 2...4

    public init(sideCount: Int = 2, piecesPerSide: Int = 4, usesBackDo: Bool = true) {
        precondition(Self.sideCounts.contains(sideCount) && piecesPerSide > 0, "no such match")
        places = Array(repeating: Array(repeating: .waiting, count: piecesPerSide), count: sideCount)
        self.usesBackDo = usesBackDo
    }

    // MARK: Reading

    public var phase: Phase {
        if let winner { return .over(winner: winner) }
        return throwsOwed > 0 ? .throwing : .moving
    }

    public var sides: Range<Int> { places.indices }

    public var piecesPerSide: Int { places[0].count }

    /// Nil for a piece that waits or has finished.
    public func station(of piece: PieceID) -> Station? { places[piece.side][piece.number].station }

    /// Stations of the pieces on the board, in the order of their numbers.
    public func stations(of side: Int) -> [Station] { places[side].compactMap(\.station) }

    public func waitingCount(of side: Int) -> Int { places[side].count { $0 == .waiting } }

    public func finishedCount(of side: Int) -> Int { places[side].count { $0 == .finished } }

    /// Every choice open now: each different unused result with each stack, and with one of
    /// the waiting pieces, which are all alike.
    public var legalMoves: [Move] {
        guard phase == .moving else { return [] }
        var results: [YutResult] = []
        for result in unused where !results.contains(result) { results.append(result) }
        return results.flatMap { result in groups.compactMap { move($0, with: result) } }
    }

    // MARK: Playing

    /// Adds the result of a throw. A result nobody can use passes the turn.
    public mutating func record(_ thrown: YutResult) {
        precondition(phase == .throwing, "no throw is due")
        let result = thrown == .backDo && !usesBackDo ? .do : thrown
        throwsOwed -= 1
        if result == .yut || result == .mo { throwsOwed += 1 }
        unused.append(result)
        endTurnIfStuck()
    }

    /// Plays one of `legalMoves`. Passes the turn when nothing is left to throw or use.
    public mutating func play(_ move: Move) {
        precondition(legalMoves.contains(move), "not a legal move")
        unused.remove(at: unused.firstIndex(of: move.result)!)
        for piece in move.captured { places[piece.side][piece.number] = .waiting }
        for piece in move.pieces { places[piece.side][piece.number] = move.route.map(Place.onBoard) ?? .finished }
        // Pieces that join become one stack, which retreats the way the last one came.
        if let route = move.route {
            for number in places[side].indices where places[side][number].station == route.station {
                places[side][number] = .onBoard(route)
            }
        }
        if !move.captured.isEmpty { throwsOwed += 1 }

        if places[side].allSatisfy({ $0 == .finished }) {
            winner = side
            throwsOwed = 0
            unused = []
        } else {
            endTurnIfStuck()
        }
    }

    // MARK: Private

    /// What moves as one: each stack, then the first waiting piece.
    private var groups: [[Int]] {
        var groups: [[Int]] = []
        for (number, place) in places[side].enumerated() {
            guard let station = place.station else { continue }
            if let stack = groups.firstIndex(where: { places[side][$0[0]].station == station }) {
                groups[stack].append(number)
            } else {
                groups.append([number])
            }
        }
        if let waiting = places[side].firstIndex(of: .waiting) { groups.append([waiting]) }
        return groups
    }

    /// Nil when `result` cannot move this group: a waiting piece cannot step back.
    private func move(_ group: [Int], with result: YutResult) -> Move? {
        let place = places[side][group[0]]
        let current: Route
        switch place {
        case .finished: return nil
        case .waiting where result.steps < 0: return nil
        case .waiting: current = Route()
        case .onBoard(let route): current = route
        }

        let route: Route?, path: [Station]
        if result.steps < 0 {
            let back = current.back()
            route = back
            path = back.stations.suffix(1)
        } else {
            let walk = current.walk(result.steps)
            route = walk.finishes ? nil : current.extended(by: walk.path)
            path = walk.path
        }
        let captured = route.map { route in
            sides.filter { $0 != side }.flatMap { other in
                places[other].indices.filter { places[other][$0].station == route.station }.map { PieceID(side: other, number: $0) }
            }
        }
        return Move(result: result, from: place.station, pieces: group.map { PieceID(side: side, number: $0) },
                    path: path, captured: captured ?? [], route: route)
    }

    private mutating func endTurnIfStuck() {
        guard phase == .moving, legalMoves.isEmpty else { return }
        side = (side + 1) % places.count
        unused = []
        throwsOwed = 1
    }
}

// MARK: - Saving

/// Decoding fails rather than returning a match that could not be played on.
extension Match: Codable {
    private enum CodingKeys: String, CodingKey {
        case pieces, side, unused, throwsOwed, winner, usesBackDo
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        places = try values.decode([[Place]].self, forKey: .pieces)
        side = try values.decode(Int.self, forKey: .side)
        unused = try values.decode([YutResult].self, forKey: .unused)
        throwsOwed = try values.decode(Int.self, forKey: .throwsOwed)
        winner = try values.decodeIfPresent(Int.self, forKey: .winner)
        usesBackDo = try values.decode(Bool.self, forKey: .usesBackDo)

        let isPlayable = Self.sideCounts.contains(places.count)
            && piecesPerSide > 0 && places.allSatisfy { $0.count == piecesPerSide }
            && sides.contains(side) && throwsOwed >= 0
            && sides.filter { finishedCount(of: $0) == piecesPerSide } == (winner.map { [$0] } ?? [])
            && (phase != .moving || !legalMoves.isEmpty)
        guard isPlayable else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "not a playable match"))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(places, forKey: .pieces)
        try values.encode(side, forKey: .side)
        try values.encode(unused, forKey: .unused)
        try values.encode(throwsOwed, forKey: .throwsOwed)
        try values.encodeIfPresent(winner, forKey: .winner)
        try values.encode(usesBackDo, forKey: .usesBackDo)
    }
}

/// "waiting", "finished", or the stations walked so far.
extension Match.Place: Codable {
    private enum OffBoard: String, Codable { case waiting, finished }

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer()
        if let place = try? value.decode(OffBoard.self) {
            self = place == .waiting ? .waiting : .finished
            return
        }
        let stations = try value.decode([Station].self)
        guard !stations.isEmpty else {
            throw DecodingError.dataCorruptedError(in: value, debugDescription: "a piece on the board stands nowhere")
        }
        self = .onBoard(Route(stations: stations))
    }

    func encode(to encoder: Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .waiting: try value.encode(OffBoard.waiting)
        case .finished: try value.encode(OffBoard.finished)
        case .onBoard(let route): try value.encode(route.stations)
        }
    }
}
