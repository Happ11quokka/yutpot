import Observation
import SwiftUI
import YutnoriRules

/// Runs a match on the screen: hands finished tosses to the rules, holds the choice being
/// made until it is confirmed, and walks the pieces.
@Observable
final class MatchModel {
    /// Something to tell the players with the next throw.
    enum News { case captured, passed }

    let throwing = YutThrowModel()
    private(set) var match: Match
    /// The board is large from the end of the throwing until the move is done.
    private(set) var isBoardOpen = false
    /// The result being used, and the move chosen for it. Nothing happens before `confirm`.
    private(set) var result: YutResult?
    private(set) var choice: Match.Move?
    /// Pieces on their way, and the station they are passing.
    private(set) var walk: (pieces: [PieceID], station: Station)?
    private(set) var isMoving = false
    private(set) var news: News?
    /// Sides played by the computer. Change it only while a person has the turn.
    var computerSides: Set<Int>
    /// Goes up whenever somebody has to act, so that the screen can let the computer do so.
    private(set) var step = 0

    /// Starts anywhere in a match, also in the middle of a choice.
    init(match: Match = Match(), computerSides: Set<Int> = []) {
        self.match = match
        self.computerSides = computerSides
        isBoardOpen = match.phase == .moving
        prepareNextStep()
    }

    /// What can be done with the chosen result.
    var moves: [Match.Move] {
        if isMoving { return [] }
        // Of the computer's moves only the one it picked is worth showing.
        if isComputerTurn { return choice.map { [$0] } ?? [] }
        return match.legalMoves.filter { $0.result == result }
    }

    var isComputerTurn: Bool {
        if case .over = match.phase { return false }
        return computerSides.contains(match.side)
    }

    /// Nobody has thrown yet.
    var isUntouched: Bool {
        match == Match(sideCount: match.sides.count, piecesPerSide: match.piecesPerSide)
            && throwing.phase != .rolling && throwing.toss.sticks.count != 2
    }

    // MARK: Players' actions

    func finishToss(_ result: YutResult) {
        guard match.phase == .throwing else { return }
        let side = match.side
        match.record(result)
        news = match.side == side ? nil : .passed
        prepareNextStep()
        guard match.phase == .moving else { return }
        Task {
            // Leave the sticks in view for a moment.
            try? await Task.sleep(for: .seconds(0.9))
            withAnimation { isBoardOpen = true }
        }
    }

    func use(_ result: YutResult) {
        guard !isMoving, !isComputerTurn else { return }
        self.result = result
        choice = moves.count == 1 ? moves[0] : nil
    }

    func choose(_ move: Match.Move) {
        guard !isMoving, !isComputerTurn else { return }
        choice = move
    }

    func confirm() {
        guard let move = choice, !isMoving, !isComputerTurn else { return }
        play(move)
    }

    func restart() {
        match = Match(sideCount: match.sides.count, piecesPerSide: match.piecesPerSide)
        news = nil
        withAnimation { isBoardOpen = false }
        prepareNextStep()
    }

    // MARK: The computer's turn

    /// Throws one toss or makes one move, slowly enough to follow. Does nothing on a person's
    /// turn. Can be cancelled and called again at any point.
    func takeComputerStep() async {
        guard isComputerTurn else { return }
        do {
            if match.phase == .throwing {
                repeat {
                    try await pause(1)
                    throwing.throwForComputer()
                    while throwing.phase == .rolling { try await Task.sleep(for: .seconds(0.05)) }
                } while throwing.toss.sticks.count == 2
            } else if !isMoving {
                let move = ComputerPlayer.move(in: match)
                result = move.result
                while !isBoardOpen { try await Task.sleep(for: .seconds(0.05)) }
                try await pause(0.8)
                withAnimation { choice = move }
                try await pause(1.4)
                play(move)
            }
        } catch {} // Cancelled.
    }

    /// Time to look. With Reduce Motion there is less to follow, so it is shorter.
    private func pause(_ seconds: Double) async throws {
        try await Task.sleep(for: .seconds(UIAccessibility.isReduceMotionEnabled ? seconds * 0.6 : seconds))
    }

    // MARK: Private

    private func play(_ move: Match.Move) {
        isMoving = true
        choice = nil
        Task {
            for station in move.path {
                withAnimation(.easeInOut(duration: 0.18)) { walk = (move.pieces, station) }
                try? await Task.sleep(for: .seconds(0.22))
            }
            let before = match
            withAnimation {
                match.play(move)
                walk = nil
            }
            let lostResults = before.unused.count > 1 && match.side != before.side
            news = !move.captured.isEmpty ? .captured : lostResults ? .passed : nil
            if match.phase == .throwing {
                // Let the players see where everything ended up.
                try? await Task.sleep(for: .seconds(0.7))
                withAnimation { isBoardOpen = false }
            }
            isMoving = false
            prepareNextStep()
        }
    }

    private func prepareNextStep() {
        throwing.acceptsThrows = match.phase == .throwing && !isComputerTurn
        step += 1
        // The computer picks both itself, in `takeComputerStep`.
        if !isComputerTurn, let next = match.legalMoves.first?.result { use(next) } else { (result, choice) = (nil, nil) }
    }
}

#if DEBUG
extension Match {
    /// The match after the results in `-playResults "geol backDo gae"`, always playing the first
    /// legal move, so that tests and screenshots can start late in a match. Results after a "|"
    /// are left to be used on the screen.
    static var staged: Match {
        var match = Match()
        let parts = (UserDefaults.standard.string(forKey: "playResults") ?? "").split(separator: "|", omittingEmptySubsequences: false)
        for (i, part) in parts.enumerated() {
            for name in part.split(separator: " ") {
                guard let result = YutResult.allCases.first(where: { "\($0)" == name }) else { fatalError("no result \(name)") }
                match.record(result)
                while i == 0, let move = match.legalMoves.first { match.play(move) }
            }
        }
        return match
    }
}

extension MatchModel {
    /// Also reads the sides the computer plays, as in `-computerSides "0 1"`.
    static var staged: MatchModel {
        let sides = (UserDefaults.standard.string(forKey: "computerSides") ?? "").split(separator: " ").compactMap { Int($0) }
        return MatchModel(match: .staged, computerSides: Set(sides))
    }
}
#endif
