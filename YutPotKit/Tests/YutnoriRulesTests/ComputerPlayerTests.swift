import Testing
import YutnoriRules

@Suite struct ComputerPlayerTests {
    // MARK: What it picks

    @Test func itCapturesRatherThanMovesOn() throws {
        var match = Match()
        try match.turn(.geol, from: nil)
        try match.turn(.do, from: nil)
        try match.turn(.gae, from: 3)
        // Side 1 can take the piece on 5 with the yut, or bring on another.
        match.record(.yut)
        match.record(.do)
        let used = match.computerUsesAllResults()
        #expect(used.contains { $0.captured.count == 1 })
    }

    @Test func itStacksWhenThatIsAsFarAsMovingOn() throws {
        var match = Match()
        try match.turn(.gae, from: nil)
        match.record(.backDo)
        match.record(.gae)
        let move = ComputerPlayer.move(in: match)
        #expect(move.from == nil && move.path.last == 2)
    }

    @Test func itStopsOnACornerForTheShortCut() throws {
        var match = Match()
        try match.turn(.gae, from: nil)
        match.record(.backDo)
        match.record(.geol)
        #expect(ComputerPlayer.move(in: match).path.last == 5)
    }

    @Test func itOrdersItsResultsToTakeAShortCut() {
        var match = Match()
        match.record(.mo)
        match.record(.geol)
        // The other order runs past the corner to 8.
        #expect(match.computerUsesAllResults().map(\.path.last) == [5, 22])
    }

    @Test func itBringsAPieceHome() throws {
        var match = Match()
        for (result, from) in [(YutResult.geol, nil), (.gae, 3), (.geol, 5), (.geol, 22)] as [(YutResult, Station?)] {
            try match.turn(result, from: from)
            match.record(.backDo)
        }
        #expect(match.stations(of: 0) == [0])
        match.record(.do)
        #expect(ComputerPlayer.move(in: match).finishes)
    }

    @Test func itMovesAThreatenedPieceOutOfReach() throws {
        var match = Match()
        try match.turn(.geol, from: nil)
        try match.turn(.do, from: nil)
        try match.turn(.geol, from: 3)
        try match.turn(.geol, from: 1)
        // The piece on 6 has the other side two behind it. Coming on would leave it there.
        match.record(.geol)
        #expect(ComputerPlayer.move(in: match).from == 6)
    }

    // MARK: Whole matches

    @Test(arguments: MatchTests.allSettings)
    func matchesBetweenComputersEndWithLegalMovesOnly(sides: Int, pieces: Int, usesBackDo: Bool) {
        for seed in 0..<25 {
            var random = SeededRandom(seed: UInt64(seed * 100 + sides * 10 + pieces))
            let winner = play(Match(sideCount: sides, piecesPerSide: pieces, usesBackDo: usesBackDo), random: &random) { match, _ in ComputerPlayer.move(in: match) }
            #expect(winner != nil, "seed \(seed) did not end")
        }
    }

    /// Against one, two and three players who pick any legal move.
    @Test(arguments: [(sides: 2, pieces: 4, atLeast: 0.8), (2, 2, 0.7), (3, 4, 0.65), (4, 4, 0.6)])
    func itBeatsPlayersWhoMoveAtRandom(sides: Int, pieces: Int, atLeast: Double) {
        let matches = 300
        var random = SeededRandom(seed: 1)
        var wins = 0
        for i in 0..<matches {
            // Everyone gets to start equally often.
            let computer = i % sides
            let winner = play(Match(sideCount: sides, piecesPerSide: pieces), random: &random) { match, random in
                match.side == computer ? ComputerPlayer.move(in: match) : match.legalMoves.randomElement(using: &random)!
            }
            if winner == computer { wins += 1 }
        }
        let share = Double(wins) / Double(matches)
        #expect(share > atLeast, "won \(wins) of \(matches)")
    }

    /// The winner, or nil when the match does not end.
    private func play(_ start: Match, random: inout SeededRandom, choose: (Match, inout SeededRandom) -> Match.Move) -> Int? {
        var match = start
        for _ in 0..<5000 {
            switch match.phase {
            case .throwing: match.record(.random(using: &random))
            case .moving:
                let move = choose(match, &random)
                #expect(match.legalMoves.contains(move))
                match.play(move)
            case .over(let winner): return winner
            }
        }
        return nil
    }
}

/// Stands in for the physics, in tests only: results as often as the spec wants them.
private extension YutResult {
    static func random(using random: inout SeededRandom) -> YutResult {
        var left = Int.random(in: 0..<1000, using: &random)
        for (result, share) in [(YutResult.backDo, 50), (.do, 160), (.gae, 370), (.geol, 290), (.yut, 85)] {
            left -= share
            if left < 0 { return result }
        }
        return .mo
    }
}

/// SplitMix64, so that a failure can be repeated.
private struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

private extension Match {
    /// One plain turn with whatever stands on `from`, or with a waiting piece.
    mutating func turn(_ result: YutResult, from: Station?) throws {
        record(result)
        play(try #require(legalMoves.first { $0.from == from }))
    }

    /// The computer's moves until its results are used up or a throw is due.
    mutating func computerUsesAllResults() -> [Move] {
        let side = side
        var moves: [Move] = []
        while self.side == side, phase == .moving {
            moves.append(ComputerPlayer.move(in: self))
            play(moves.last!)
        }
        return moves
    }
}

@Suite struct SeatingTests {
    @Test func aloneTheComputerPlaysEverybodyElse() {
        var settings = MatchSettings.forNewcomers
        #expect(settings.isAlone && settings.sides.map(\.isComputer) == [false, true])
        settings.sideCount = 4
        #expect(!settings.isAlone, "new sides are people until somebody says otherwise")
        settings.seat(alone: true)
        #expect(settings.sides.map(\.isComputer) == [false, true, true, true])
        settings.seat(alone: false)
        #expect(!settings.isAlone && settings == {
            var four = MatchSettings()
            four.sideCount = 4
            return four
        }())
    }
}
