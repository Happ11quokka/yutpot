/// The computer opponent: picks one of `legalMoves`. It has one strength.
///
/// Sees what a person at the board sees, which is the match and the results already thrown.
/// It never learns or influences a throw; `odds` is only common knowledge about yut.
public enum ComputerPlayer {
    /// The best move by looking at every way to use the results in hand. Call when a move is due.
    public static func move(in match: Match) -> Match.Move {
        let moves = match.legalMoves
        precondition(!moves.isEmpty, "no move is due")
        var best = moves[0], bestScore = -Double.infinity
        for move in moves {
            let score = score(after: move, in: match, lookahead: 2)
            // Equal scores can differ by rounding; the first one stays.
            if score > bestScore + 1e-9 { (best, bestScore) = (move, score) }
        }
        return best
    }

    /// - Parameter lookahead: How many more results of this turn to try out. A hand of more
    ///   than three is rare, and trying all of it would take too long.
    private static func score(after move: Match.Move, in match: Match, lookahead: Int) -> Double {
        let side = match.side
        var next = match
        next.play(move)
        guard lookahead > 0, next.side == side, next.phase == .moving else { return score(of: next, for: side) }
        return next.legalMoves.map { score(after: $0, in: next, lookahead: lookahead - 1) }.max()!
    }

    // MARK: Judging a position, in turns

    /// How many turns `side` is ahead of the others.
    private static func score(of match: Match, for side: Int) -> Double {
        if case .over(let winner) = match.phase { return winner == side ? .infinity : -.infinity }
        let others = match.sides.filter { $0 != side }
        var score = others.map { turnsLeft(for: $0, in: match) }.reduce(0, +) / Double(others.count)
        score -= turnsLeft(for: side, in: match)
        score -= expectedLoss(of: side, in: match)
        if match.side == side {
            score += Double(match.throwsOwed)
            score += match.unused.map { Double($0.steps) / stepsPerTurn }.reduce(0, +)
        }
        return score
    }

    /// Turns to bring every piece home. A stack counts once, because it moves as one.
    private static func turnsLeft(for side: Int, in match: Match) -> Double {
        Double(match.waitingCount(of: side)) * turnsFromWaiting
            + Set(match.stations(of: side)).map { turnsHome[$0]! }.reduce(0, +)
    }

    /// What captures before the next turn cost on average.
    private static func expectedLoss(of side: Int, in match: Match) -> Double {
        let stations = match.stations(of: side)
        return Set(stations).map { station in
            let isSafe = match.sides.filter { $0 != side }.map { 1 - chance(of: $0, reaching: station, in: match) }.reduce(1, *)
            let piecesLost = Double(stations.count { $0 == station })
            // The captor also throws once more.
            return (1 - isSafe) * (piecesLost * turnsFromWaiting - turnsHome[station]! + 1)
        }.reduce(0, +)
    }

    /// The chance that `side` can land on `station` in one turn with a single result.
    /// Leaves out back-do, which seldom matters.
    private static func chance(of side: Int, reaching station: Station, in match: Match) -> Double {
        var starts = Set(match.stations(of: side).map(Optional.some))
        if match.waitingCount(of: side) > 0 { starts.insert(nil) }
        var hits = 0.0, throwsAgain = 0.0
        for (result, share) in odds where result.steps > 0 {
            let isHit = starts.contains { start in
                let walk = walk(result, from: start)
                return !walk.finishes && walk.path.last == station
            }
            if isHit { hits += share } else if result.isThrownAgain { throwsAgain += share }
        }
        return hits / (1 - throwsAgain)
    }

    // MARK: Common knowledge

    /// How often each result comes up, from the spec.
    private static let odds: [(result: YutResult, share: Double)] = [
        (.backDo, 0.05), (.do, 0.16), (.gae, 0.37), (.geol, 0.29), (.yut, 0.085), (.mo, 0.045),
    ]

    private static let stepsPerTurn = odds.map { Double($0.result.steps) * $0.share }.reduce(0, +)
        / odds.filter { !$0.result.isThrownAgain }.map(\.share).reduce(0, +)

    /// Turns a lone piece needs on average to come home from where it stopped. Short cuts
    /// count for themselves: a corner is much closer to home than the stations around it.
    private static let turnsHome: [Station: Double] = {
        var known: [Station: Double] = [:]
        for station in Station.all { known[station] = turns(from: station, known: &known) }
        return known
    }()

    private static let turnsFromWaiting: Double = {
        var known = turnsHome
        return turns(from: nil, known: &known)
    }()

    /// Counts a back-do as a turn that leads nowhere.
    private static func turns(from station: Station?, known: inout [Station: Double]) -> Double {
        if let station, let turns = known[station] { return turns }
        var sum = 0.0, movingOn = 0.0
        for (result, share) in odds {
            if !result.isThrownAgain { sum += share }
            guard result.steps > 0 else { continue }
            movingOn += share
            let walk = walk(result, from: station)
            if !walk.finishes { sum += share * turns(from: walk.path.last, known: &known) }
        }
        let turns = sum / movingOn
        if let station { known[station] = turns }
        return turns
    }

    private static func walk(_ result: YutResult, from station: Station?) -> (path: [Station], finishes: Bool) {
        Route(stations: station.map { [$0] } ?? []).walk(result.steps)
    }
}

private extension YutResult {
    var isThrownAgain: Bool { self == .yut || self == .mo }
}
