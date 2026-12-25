import Foundation
import MatchRecords
import Testing
import YutnoriRules
@testable import YutPot

/// Which piece goes when somebody chooses on the board. What a move does is tested in YutPotKit.
@Suite final class MatchChoiceTests {
    private let records = MatchRecords(folder: FileManager.default.temporaryDirectory.appending(path: "MatchChoiceTests-\(UUID().uuidString)"))

    /// Side 0 has pieces on these stations and one result to use.
    private func model(_ stations: [Int], _ result: YutResult) throws -> MatchModel {
        let own = stations.map { "[\($0)]" } + Array(repeating: #""waiting""#, count: 4 - stations.count)
        let text = #"{"pieces":[[\#(own.joined(separator: ","))],["waiting","waiting","waiting","waiting"]],"side":0,"#
            + #""unused":["\#(result.rawValue)"],"throwsOwed":0,"usesBackDo":true}"#
        let match = try JSONDecoder().decode(Match.self, from: Data(text.utf8))
        return MatchModel(SavedMatch(settings: MatchSettings(), match: match), records: records)
    }

    private func move(of number: Int, in model: MatchModel) throws -> Match.Move {
        try #require(model.moves.first { $0.pieces == [PieceID(side: 0, number: number)] })
    }

    /// Two pieces whose ways meet: on the last stretch by both roads, and where the short cut joins it.
    nonisolated private static let meeting: [(stations: [Int], result: YutResult, goal: Int)] = [([14, 24], .do, 15), ([13, 23], .gae, 15), ([19, 28], .do, 0)]

    @Test(arguments: meeting, [0, 1])
    func theChosenPieceGoesToAGoalItSharesAndTheOtherStays(place: (stations: [Int], result: YutResult, goal: Int), number: Int) throws {
        let model = try model(place.stations, place.result), move = try move(of: number, in: model)
        model.choose(move)
        #expect(model.goals.map(\.station) == [Station(place.goal)] && model.goals[0].move == move)
        model.choose(model.goals[0])
        #expect(model.choice == move, "touching the goal exchanges nothing")
        model.confirm()
        let match = try #require(records.current).match
        #expect(match.station(of: PieceID(side: 0, number: number)) == Station(place.goal))
        #expect(match.station(of: PieceID(side: 0, number: 1 - number)) == Station(place.stations[1 - number]))
    }

    @Test(arguments: meeting)
    func aSharedGoalDoesNotPickAPiece(place: (stations: [Int], result: YutResult, goal: Int)) throws {
        let model = try model(place.stations, place.result)
        #expect(model.choice == nil)
        let goals = model.goals.filter { $0.station == Station(place.goal) }
        #expect(goals.count == 1 && goals[0].moves.count == 2 && goals[0].move == nil)
        model.choose(goals[0])
        #expect(model.choice == nil)
    }

    @Test func aGoalOnlyOnePieceReachesPicksIt() throws {
        let model = try model([14, 24], .do)
        model.choose(try #require(model.goals.first { $0.station == 1 }))
        #expect(model.choice?.from == nil && model.choice?.path == [1])
        #expect(model.goals.map(\.station) == [1], "the goals of the others are gone")
    }

    @Test(arguments: [0, 1, 2])
    func eachOfSeveralPiecesThatCanGoHomeCanBeChosen(number: Int) throws {
        let model = try model([19, 28, 18], .geol)
        let home = try #require(model.goals.first { $0.station == nil })
        #expect(home.moves.count == 3 && home.move == nil)
        model.choose(home)
        #expect(model.choice == nil, "not simply the first of them")
        let move = try move(of: number, in: model)
        model.choose(move)
        #expect(model.goals.map(\.move) == [move])
        model.confirm()
        let match = try #require(records.current).match
        #expect(match.finishedCount(of: 0) == 1 && match.station(of: PieceID(side: 0, number: number)) == nil)
    }

    @Test func aPieceStandingOnTheGoalCanStillBeChosen() throws {
        let model = try model([1, 3], .gae)
        model.choose(try move(of: 0, in: model))
        #expect(model.goals.map(\.station) == [3])
        model.choose(try move(of: 1, in: model))
        #expect(model.goals.map(\.station) == [5])
        model.confirm()
        let match = try #require(records.current).match
        #expect(match.stations(of: 0) == [1, 5])
    }

    @Test func theComputerWaitsWhileTheTableIsCovered() async throws {
        var settings = MatchSettings()
        settings.setComputer(true, ofSide: 0)
        let model = MatchModel(SavedMatch(settings: settings), records: records)
        var isCovered = true
        model.throwing.isCovered = { isCovered }
        let turn = Task { await model.takeComputerStep() }
        try await Task.sleep(for: .seconds(2.5))
        #expect(model.throwing.phase == .ready)
        isCovered = false
        try await Task.sleep(for: .seconds(1.5))
        #expect(model.throwing.phase == .rolling)
        turn.cancel()
    }
}
