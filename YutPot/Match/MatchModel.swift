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

    /// Starts anywhere in a match, also in the middle of a choice.
    init(match: Match = Match()) {
        self.match = match
        isBoardOpen = match.phase == .moving
        prepareNextStep()
    }

    /// What can be done with the chosen result.
    var moves: [Match.Move] { isMoving ? [] : match.legalMoves.filter { $0.result == result } }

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
        guard !isMoving else { return }
        self.result = result
        choice = moves.count == 1 ? moves[0] : nil
    }

    func choose(_ move: Match.Move) {
        guard !isMoving else { return }
        choice = move
    }

    func confirm() {
        guard let move = choice, !isMoving else { return }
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
            GameFeedback.shared.play(match.phase == .over(winner: before.side) ? .win : move.captured.isEmpty ? .piecePlaced : .capture)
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

    func restart() {
        match = Match()
        GameFeedback.shared.newMatch()
        news = nil
        withAnimation { isBoardOpen = false }
        prepareNextStep()
    }

    // MARK: Private

    private func prepareNextStep() {
        throwing.acceptsThrows = match.phase == .throwing
        if let next = match.legalMoves.first?.result { use(next) } else { (result, choice) = (nil, nil) }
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
#endif
