import Testing
import YutnoriRules

/// Drives a match only through what a player can do: throw results and play legal moves.
@Suite struct MatchTests {
    // MARK: Moving

    @Test(arguments: [(YutResult.do, 1), (.gae, 2), (.geol, 3)])
    func aResultMovesThatManyStations(result: YutResult, station: Int) throws {
        var match = Match()
        match.toss(result)
        try match.move(result, from: nil)
        #expect(match.stations(of: 0) == [.init(station)])
    }

    @Test(arguments: [(YutResult.yut, 4), (.mo, 5)])
    func yutAndMoMoveFourAndFive(result: YutResult, station: Int) throws {
        var match = Match()
        match.toss(result, .do)
        try match.move(result, from: nil)
        #expect(match.stations(of: 0) == [.init(station)])
    }

    @Test func theTurnGoesToTheOtherSideAndBack() throws {
        var match = Match()
        #expect(match.side == 0)
        try match.turn(.do, from: nil)
        #expect(match.side == 1 && match.phase == .throwing)
        try match.turn(.gae, from: nil)
        #expect(match.side == 0)
    }

    @Test func movesShowWhereTheyLeadBeforeAnythingChanges() throws {
        var match = Match()
        match.toss(.mo, .geol)
        try match.move(.mo, from: nil)
        let before = match
        let moves = match.legalMoves
        #expect(moves.map(\.from) == [5, nil])
        #expect(moves.map(\.path) == [[20, 21, 22], [1, 2, 3]])
        #expect(match == before)
    }

    // MARK: Back-do

    @Test func backDoTakesOneStepBack() throws {
        var match = Match()
        try match.turn(.geol, from: nil)
        match.passTurn()
        try match.turn(.backDo, from: 3)
        #expect(match.stations(of: 0) == [2])
    }

    @Test func backDoWithNothingOnTheBoardPassesTheTurn() {
        var match = Match()
        match.toss(.backDo)
        #expect(match.side == 1 && match.phase == .throwing)
        #expect(match.unused.isEmpty && match.legalMoves.isEmpty)
    }

    @Test func backDoIsNoMoveForAWaitingPiece() throws {
        var match = Match()
        try match.turn(.do, from: nil)
        match.passTurn()
        match.toss(.backDo)
        #expect(match.legalMoves.map(\.from) == [1])
    }

    @Test func backDoCanFollowAnotherResultOfTheSameTurn() throws {
        var match = Match()
        match.toss(.yut, .backDo)
        #expect(match.legalMoves.map(\.result) == [.yut], "nothing can step back yet")
        try match.move(.yut, from: nil)
        try match.move(.backDo, from: 4)
        #expect(match.stations(of: 0) == [3])
        #expect(match.side == 1)
    }

    @Test func aBackDoLeftWithNothingOnTheBoardIsLost() throws {
        var match = Match()
        try match.walk(Way.toStart)
        match.toss(.yut, .backDo)
        try match.move(.yut, from: 0)
        #expect(match.finishedCount(of: 0) == 1)
        #expect(match.side == 1 && match.unused.isEmpty)
    }

    @Test func backDoFromTheFirstStationReachesTheStartAndThenAnyStepFinishes() throws {
        var match = Match()
        try match.turn(.do, from: nil)
        match.passTurn()
        try match.turn(.backDo, from: 1)
        #expect(match.stations(of: 0) == [0])
        #expect(match.finishedCount(of: 0) == 0)
        match.passTurn()
        try match.turn(.do, from: 0)
        #expect(match.finishedCount(of: 0) == 1)
    }

    @Test func aSecondBackDoFromTheStartGoesOnBackAlongTheOuterRing() throws {
        var match = Match()
        try match.turn(.do, from: nil)
        for from in [1, 0, 19] as [Station] {
            match.passTurn()
            try match.turn(.backDo, from: from)
        }
        #expect(match.stations(of: 0) == [18])
    }

    /// The way in, the junction it ends on, and where one back-do leads from there.
    private static let junctions: [(way: [YutResult], junction: Station, behind: Station)] = [
        (Way.toFirstCorner, 5, 4),
        // The centre, reached from either corner.
        (Way.toFirstCorner + [.geol], 22, 21), (Way.toSecondCorner + [.geol], 22, 26),
        // The last corner, reached round the outside or through the centre.
        (Way.toFirstCorner + [.gae, .gae, .gae], 15, 24), (Way.toLastCorner, 15, 14),
        // The start, reached by the short cut or round the outside.
        (Way.toStart, 0, 28), ([.geol, .geol, .geol, .gae, .geol, .geol, .geol], 0, 19),
        // One step into a short cut goes back to its corner.
        (Way.toFirstCorner + [.do], 20, 5),
    ]

    @Test(arguments: junctions)
    func backDoRetreatsTheWayThePieceCame(way: [YutResult], junction: Station, behind: Station) throws {
        var match = Match()
        try match.walk(way)
        #expect(match.stations(of: 0) == [junction])
        try match.turn(.backDo, from: junction)
        #expect(match.stations(of: 0) == [behind])
    }

    @Test func steppingBackOntoACornerOpensItsShortCut() throws {
        var match = Match()
        try match.walk([.geol, .geol])
        #expect(match.stations(of: 0) == [6])
        try match.turn(.backDo, from: 6)
        match.passTurn()
        try match.turn(.do, from: 5)
        #expect(match.stations(of: 0) == [20])
    }

    @Test func backDoCapturesToo() throws {
        var match = Match()
        try match.turn(.geol, from: nil)
        try match.turn(.gae, from: nil)
        try match.turn(.backDo, from: 3)
        #expect(match.stations(of: 0) == [2] && match.stations(of: 1).isEmpty)
        #expect(match.side == 0 && match.phase == .throwing)
    }

    // MARK: Short cuts

    /// Where a piece stops, and where three more steps take it.
    private static let stops: [(way: [YutResult], stop: Station, end: Station)] = [
        (Way.toFirstCorner, 5, 22), ([.geol, .geol], 6, 9),
        (Way.toSecondCorner, 10, 22), ([.geol, .geol, .geol, .gae], 11, 14),
        (Way.toLastCorner, 15, 18),
    ]

    @Test(arguments: stops)
    func onlyAnExactStopOnACornerTakesTheShortCut(way: [YutResult], stop: Station, end: Station) throws {
        var match = Match()
        try match.walk(way)
        #expect(match.stations(of: 0) == [stop])
        try match.turn(.geol, from: stop)
        #expect(match.stations(of: 0) == [end])
    }

    @Test func thereIsNoShortCutAtTheLastCorner() throws {
        var match = Match()
        try match.walk(Way.toLastCorner)
        match.toss(.do)
        #expect(match.legalMoves.first?.path == [16])
    }

    private static let centrePaths: [(way: [YutResult], stop: Station, path: [Station])] = [
        // An exact stop on the centre heads for the start, whichever corner it came from.
        (Way.toFirstCorner + [.geol], 22, [27, 28]), (Way.toSecondCorner + [.geol], 22, [27, 28]),
        // Passing the centre goes straight on.
        (Way.toFirstCorner + [.gae], 21, [22, 23]), (Way.toSecondCorner + [.gae], 26, [22, 27]),
    ]

    @Test(arguments: centrePaths)
    func theCentreTurnsOnlyPiecesThatStoppedThere(way: [YutResult], stop: Station, path: [Station]) throws {
        var match = Match()
        try match.walk(way)
        match.toss(.gae)
        #expect(match.legalMoves.first { $0.from == stop }?.path == path)
    }

    @Test func aShortCutCanLeadThroughTheCentreToTheLastCorner() throws {
        var match = Match()
        try match.walk(Way.toFirstCorner + [.do, .geol, .gae])
        #expect(match.stations(of: 0) == [15])
    }

    // MARK: Finishing

    @Test func landingOnTheStartIsNotFinishingButPassingItIs() throws {
        var match = Match()
        try match.walk(Way.toStart)
        #expect(match.stations(of: 0) == [0] && match.finishedCount(of: 0) == 0)
        match.toss(.do)
        let move = try #require(match.legalMoves.first { $0.from == 0 })
        #expect(move.finishes && move.path.isEmpty)
        match.play(move)
        #expect(match.stations(of: 0).isEmpty && match.finishedCount(of: 0) == 1)
    }

    @Test func aLongThrowPassesTheStart() throws {
        var match = Match()
        try match.walk(Way.toFirstCorner + [.geol, .gae])
        match.toss(.gae)
        let move = try #require(match.legalMoves.first { $0.from == 28 })
        #expect(move.finishes && move.path == [0])
        match.play(move)
        #expect(match.finishedCount(of: 0) == 1)
    }

    @Test func aPieceOnTheStartCanStillBeCaptured() throws {
        var match = Match()
        try match.turn(.do, from: nil)
        match.passTurn()
        try match.turn(.backDo, from: 1)
        try match.turn(.do, from: nil)
        try match.turn(.gae, from: nil)
        // Side 0 has a piece on the start and side 1 steps back onto it.
        try match.turn(.backDo, from: 1)
        #expect(match.stations(of: 0) == [2] && match.stations(of: 1) == [0])
        #expect(match.throwsOwed == 1)
    }

    // MARK: Capturing and stacking

    @Test func aCapturedPieceStartsOverAndTheCaptorThrowsAgain() throws {
        var match = Match()
        try match.turn(.gae, from: nil)
        match.toss(.gae)
        let move = try #require(match.legalMoves.first)
        #expect(move.captured == [PieceID(side: 0, number: 0)])
        match.play(move)
        #expect(match.waitingCount(of: 0) == 4 && match.stations(of: 1) == [2])
        #expect(match.side == 1 && match.phase == .throwing && match.throwsOwed == 1)
        try match.turn(.do, from: nil)
        #expect(match.side == 0, "one capture earns one throw")
    }

    @Test func passingOverAPieceDoesNotCaptureIt() throws {
        var match = Match()
        try match.turn(.gae, from: nil)
        try match.turn(.geol, from: nil)
        #expect(match.stations(of: 0) == [2] && match.side == 0)
    }

    @Test func aStackMovesTogether() throws {
        var match = Match()
        try match.turn(.gae, from: nil)
        match.passTurn()
        try match.turn(.gae, from: nil)
        #expect(match.stations(of: 0) == [2, 2])
        match.passTurn()
        match.toss(.geol)
        let move = try #require(match.legalMoves.first { $0.from == 2 })
        #expect(move.pieces.count == 2)
        match.play(move)
        #expect(match.stations(of: 0) == [5, 5])
        match.passTurn()
        try match.turn(.backDo, from: 5)
        #expect(match.stations(of: 0) == [4, 4])
    }

    @Test func aStackFinishesTogether() throws {
        var match = Match()
        try match.walk(Way.toStart)
        try match.walk(Way.toStart)
        #expect(match.stations(of: 0) == [0, 0])
        try match.turn(.do, from: 0)
        #expect(match.finishedCount(of: 0) == 2)
    }

    @Test func aStackIsCapturedTogetherForOneThrow() throws {
        var match = Match()
        try match.turn(.gae, from: nil)
        match.passTurn()
        try match.turn(.gae, from: nil)
        match.toss(.gae)
        try match.move(.gae, from: nil)
        #expect(match.waitingCount(of: 0) == 4)
        #expect(match.throwsOwed == 1)
    }

    @Test func aStackRetreatsTheWayThePieceThatJoinedLastCame() throws {
        var match = Match()
        try match.walk(Way.toFirstCorner + [.geol])
        // The second piece reaches the centre from the other corner.
        try match.walk(Way.toSecondCorner)
        try match.turn(.geol, from: 10)
        #expect(match.stations(of: 0) == [22, 22])
        match.passTurn()
        try match.turn(.backDo, from: 22)
        #expect(match.stations(of: 0) == [26, 26])
    }

    // MARK: Extra throws

    @Test(arguments: [YutResult.yut, .mo])
    func yutAndMoAreThrownAgainBeforeMoving(result: YutResult) {
        var match = Match()
        match.record(result)
        #expect(match.phase == .throwing && match.side == 0 && match.throwsOwed == 1)
        #expect(match.legalMoves.isEmpty)
        match.record(result)
        #expect(match.phase == .throwing)
        match.record(.gae)
        #expect(match.phase == .moving)
        #expect(match.unused == [result, result, .gae])
    }

    @Test(arguments: [YutResult.yut, .mo])
    func capturingWithYutOrMoEarnsBothThrows(result: YutResult) throws {
        var match = Match()
        // Side 0 stands where a yut or mo lands, then moves another piece.
        try match.walk(result == .yut ? [.geol, .do] : Way.toFirstCorner)
        try match.turn(.do, from: nil)

        match.record(result)
        #expect(match.throwsOwed == 1, "the first extra throw is for the yut or mo")
        match.record(.geol)
        #expect(match.phase == .moving)
        try match.move(result, from: nil)
        #expect(match.throwsOwed == 1, "the second is for the capture")
        #expect(match.side == 1 && match.phase == .throwing)
        #expect(match.unused == [.geol], "what is left can still be used after that throw")
        match.record(.do)
        #expect(match.unused == [.geol, .do])
    }

    @Test func aCaptureOnTheLastResultKeepsTheTurn() throws {
        var match = Match()
        try match.turn(.do, from: nil)
        match.toss(.yut, .do)
        try match.move(.yut, from: nil)
        try match.move(.do, from: nil)
        #expect(match.side == 1 && match.phase == .throwing && match.unused.isEmpty)
    }

    // MARK: Using several results

    @Test func resultsCanBeUsedInAnyOrderOnAnyPiece() throws {
        var thrown = Match()
        thrown.toss(.mo, .do)
        #expect(Set(thrown.legalMoves.map(\.result)) == [.mo, .do])

        // Mo first stops on the corner, so the do takes the short cut.
        var match = thrown
        try match.move(.mo, from: nil)
        try match.move(.do, from: 5)
        #expect(match.stations(of: 0) == [20])
        // Do first runs past the corner.
        match = thrown
        try match.move(.do, from: nil)
        try match.move(.mo, from: 1)
        #expect(match.stations(of: 0) == [6])
        // Or one piece each.
        match = thrown
        try match.move(.do, from: nil)
        try match.move(.mo, from: nil)
        #expect(match.stations(of: 0) == [1, 5])
        #expect(match.side == 1)
    }

    @Test func equalResultsAreOfferedOnceAndUsedOneByOne() throws {
        var match = Match()
        match.toss(.yut, .yut, .gae)
        #expect(match.legalMoves.map(\.result) == [.yut, .gae])
        try match.move(.yut, from: nil)
        #expect(match.unused == [.yut, .gae])
        #expect(match.side == 0)
    }

    // MARK: Winning

    @Test func theSideWhoseLastPieceFinishesWins() throws {
        var match = Match()
        for _ in 1...3 {
            try match.walk(Way.toStart)
            try match.turn(.do, from: 0)
            match.passTurn()
        }
        #expect(match.finishedCount(of: 0) == 3 && match.phase == .throwing)
        try match.walk(Way.toStart)
        // The yut left over does not matter once everybody is home.
        match.toss(.yut, .do)
        try match.move(.do, from: 0)
        #expect(match.phase == .over(winner: 0))
        #expect(match.legalMoves.isEmpty)
    }

    // MARK: Settings

    static let allSettings: [(sides: Int, pieces: Int, usesBackDo: Bool)] = [2, 3, 4].flatMap { sides in
        [4, 2].flatMap { pieces in [true, false].map { (sides, pieces, $0) } }
    }

    @Test(arguments: allSettings)
    func aWholeMatchCanBePlayedToTheEnd(sides: Int, pieces: Int, usesBackDo: Bool) {
        var match = Match(sideCount: sides, piecesPerSide: pieces, usesBackDo: usesBackDo)
        #expect(match.sides == 0..<sides && match.piecesPerSide == pieces)
        let results: [YutResult] = [.gae, .geol, .do, .yut, .gae, .backDo, .geol, .mo, .gae, .do, .geol]
        var turn = 0
        while turn < 5000 {
            let before = match
            switch match.phase {
            case .throwing: match.record(results[turn % results.count])
            case .moving: match.play(match.legalMoves[turn % match.legalMoves.count])
            case .over(let winner):
                #expect(match.finishedCount(of: winner) == pieces)
                #expect(match.sides.count { match.finishedCount(of: $0) == pieces } == 1)
                return
            }
            #expect(match.side == before.side || match.side == (before.side + 1) % sides, "sides take turns in order")
            #expect(usesBackDo || !match.unused.contains(.backDo))
            for side in match.sides {
                #expect(match.stations(of: side).count + match.waitingCount(of: side) + match.finishedCount(of: side) == pieces)
                for other in match.sides where other != side {
                    #expect(Set(match.stations(of: side)).isDisjoint(with: match.stations(of: other)))
                }
            }
            turn += 1
        }
        Issue.record("the match did not end")
    }

    @Test(arguments: [2, 3, 4])
    func everySideGetsItsTurnBeforeTheFirstComesBack(sides: Int) {
        var match = Match(sideCount: sides)
        for side in [Int](0..<sides) + [0] {
            #expect(match.side == side)
            match.passTurn()
        }
    }

    @Test func aThirdSideCapturesAndIsCaptured() throws {
        var match = Match(sideCount: 3)
        try match.turn(.do, from: nil)
        try match.turn(.gae, from: nil)
        match.toss(.gae)
        #expect(match.legalMoves.first?.captured == [PieceID(side: 1, number: 0)])
        try match.move(.gae, from: nil)
        #expect(match.side == 2 && match.phase == .throwing)
        try match.turn(.geol, from: nil)
        #expect(match.side == 0)
        try match.turn(.do, from: 1)
        #expect(match.stations(of: 0) == [2] && match.stations(of: 2) == [3])
        #expect(match.side == 0 && match.throwsOwed == 1)
    }

    @Test func twoPiecesAreEnoughToWinAQuickMatch() throws {
        var match = Match(piecesPerSide: 2)
        for piece in 1...2 {
            try match.walk(Way.toStart)
            try match.turn(.do, from: 0)
            #expect(match.finishedCount(of: 0) == piece)
            if piece == 1 { match.passTurn() }
        }
        #expect(match.phase == .over(winner: 0))
    }

    @Test func withoutBackDoTheSameThrowCountsAsADo() throws {
        var match = Match(usesBackDo: false)
        match.record(.backDo)
        #expect(match.unused == [.do] && match.phase == .moving && match.side == 0)
        try match.move(.do, from: nil)
        #expect(match.stations(of: 0) == [1])
        try match.turn(.gae, from: nil)
        match.record(.backDo)
        try match.move(.do, from: 1)
        #expect(match.stations(of: 0) == [2], "forwards, and onto the other side")
        #expect(match.throwsOwed == 1 && match.side == 0)
    }

    @Test func sidesKeepDifferentAnimals() {
        var settings = MatchSettings()
        #expect(settings.sides.map(\.animal) == [.tiger, .magpie] && settings.piecesPerSide == 4 && settings.usesBackDo)
        settings.setAnimal(.rabbit, ofSide: 0)
        settings.sideCount = 4
        #expect(settings.sides.map(\.animal) == [.rabbit, .magpie, .tiger, .turtle])
        settings.setAnimal(.turtle, ofSide: 1)
        #expect(settings.sides.map(\.animal) == [.rabbit, .turtle, .tiger, .magpie], "the two change places")
        settings.sideCount = 2
        #expect(settings.sides.map(\.animal) == [.rabbit, .turtle])
    }
}

/// Ways for one piece without a yut or mo, so every step is a turn of its own.
private enum Way {
    static let toFirstCorner: [YutResult] = [.geol, .gae]
    static let toSecondCorner: [YutResult] = [.geol, .geol, .geol, .do]
    static let toLastCorner: [YutResult] = [.geol, .geol, .geol, .gae, .geol, .do]
    /// By the short cut from the first corner.
    static let toStart: [YutResult] = toFirstCorner + [.geol, .geol]
}

private extension Match {
    mutating func toss(_ results: YutResult...) { results.forEach { record($0) } }

    /// Plays `result` with whatever stands on `from`, or with a waiting piece.
    mutating func move(_ result: YutResult, from: Station?) throws {
        play(try #require(legalMoves.first { $0.result == result && $0.from == from }, "\(result) from \(String(describing: from))"))
    }

    /// One plain turn.
    mutating func turn(_ result: YutResult, from: Station?) throws {
        toss(result)
        try move(result, from: from)
    }

    /// Brings a waiting piece onto the board and along `way`, while the other side has nothing to move.
    mutating func walk(_ way: [YutResult]) throws {
        var station: Station?
        for result in way {
            record(result)
            let move = try #require(legalMoves.first { $0.from == station })
            play(move)
            station = move.path.last
            passTurn()
        }
    }

    /// A back-do with nothing on the board.
    mutating func passTurn() {
        let before = side
        record(.backDo)
        #expect(side != before)
    }
}
