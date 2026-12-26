import MatchRecords
import Observation
import SwiftUI
import YutnoriRules

/// Runs a match on the screen: hands finished tosses to the rules, holds the choice being
/// made until it is confirmed, walks the pieces, and saves every step.
@Observable
final class MatchModel {
    /// Something to tell the players with the next throw.
    enum News { case captured, passed }

    let throwing = YutThrowModel(place: .match)
    private(set) var match: Match
    /// The board is large from the end of the throwing until the move is done.
    private(set) var isBoardOpen = false
    /// The result being used, and the move chosen for it. Nothing happens before `confirm`.
    private(set) var result: YutResult?
    private(set) var choice: Match.Move?
    /// Pieces on their way, and the station they are passing.
    private(set) var walk: (pieces: [PieceID], station: Station)?
    private(set) var isMoving = false
    /// The way the last piece went, until the next one is thrown for.
    private(set) var trail: [Station] = []
    private(set) var news: News?
    let settings: MatchSettings
    /// Goes up whenever somebody has to act, so that the screen can let the computer do so.
    private(set) var step = 0

    /// What is on disk. It is ahead of `match` while pieces walk.
    @ObservationIgnored private var saved: SavedMatch
    @ObservationIgnored private let records: MatchRecords
    /// For the records of use, since the match was opened.
    @ObservationIgnored private var throwCount = 0
    @ObservationIgnored private var captureCount = 0
    @ObservationIgnored private var wasResumed: Bool

    /// Starts anywhere in a match, also in the middle of a throw or a choice.
    init(_ saved: SavedMatch, records: MatchRecords, isResumed: Bool = false) {
        wasResumed = isResumed
        self.saved = saved
        self.records = records
        settings = saved.settings
        match = saved.match
        isBoardOpen = match.phase != .throwing
        if !saved.firstPair.isEmpty { throwing.resume(after: saved.firstPair) }
        prepareNextStep()
    }

    func animal(of side: Int) -> Animal { settings.sides[side].animal }

    /// What can be done with the chosen result.
    var moves: [Match.Move] {
        if isMoving { return [] }
        // Of the computer's moves only the one it picked is worth showing.
        if isComputerTurn { return choice.map { [$0] } ?? [] }
        return match.legalMoves.filter { $0.result == result }
    }

    /// Where moves lead. Several pieces may reach the same place, and then it does not say which of them goes.
    struct Goal: Identifiable {
        /// Nil for bringing a piece home.
        let station: Station?
        fileprivate(set) var moves: [Match.Move]
        /// Nil when a piece has to be chosen first.
        var move: Match.Move? { moves.count == 1 ? moves[0] : nil }
        var id: Station? { station }
    }

    /// Once a piece is chosen only its own goal is left, so a goal never exchanges one piece for another.
    var goals: [Goal] {
        var goals: [Goal] = []
        for move in choice.map({ [$0] }) ?? moves {
            let station = move.finishes ? nil : move.path.last
            if let i = goals.firstIndex(where: { $0.station == station }) { goals[i].moves.append(move) } else { goals.append(Goal(station: station, moves: [move])) }
        }
        return goals
    }

    var isComputerTurn: Bool {
        if case .over = match.phase { return false }
        return settings.sides[match.side].isComputer
    }

    // MARK: Players' actions

    /// Call when the sticks on the table changed.
    func update(with toss: YutToss) {
        guard match.phase == .throwing else { return }
        if let result = toss.result { finishToss(result) } else if !toss.sticks.isEmpty { save(match, firstPair: toss.sticks) }
    }

    private func finishToss(_ result: YutResult) {
        let side = match.side
        throwCount += 1
        match.record(result)
        trail = []
        save(match)
        news = match.side == side ? nil : .passed
        prepareNextStep()
        guard match.phase == .moving else { return }
        Task {
            // Leave the sticks in view for a moment.
            try? await Task.sleep(for: .seconds(0.9))
            withMotion { isBoardOpen = true }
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
        (throwCount, captureCount, wasResumed) = (0, 0, false)
        Usage.shared.log(.matchStart(settings, .again))
        saved = records.begin(settings)
        match = saved.match
        GameFeedback.shared.newMatch()
        news = nil
        trail = []
        withMotion { isBoardOpen = false }
        prepareNextStep()
    }

    /// Call when its screen is left.
    func leave() {
        if case .over = match.phase { Notices.shared.offer() } else { Usage.shared.log(.matchLeave(settings, piecesHome: match.piecesHome, throwCount: throwCount)) }
    }

    /// Goes to a goal, unless several pieces could.
    func choose(_ goal: Goal) { if let move = goal.move { choose(move) } }

    // MARK: The computer's turn

    /// Makes one throw or one move, slowly enough to follow. Does nothing on a person's turn.
    /// Can be cancelled and called again at any point.
    func takeComputerStep() async {
        guard isComputerTurn else { return }
        do {
            if match.phase == .throwing {
                repeat {
                    try await pause(1)
                    try await Announcer.shared.finish()
                    throwing.throwForComputer()
                    while throwing.phase == .rolling { try await Task.sleep(for: .seconds(0.05)) }
                } while throwing.toss.sticks.count == 2
            } else if !isMoving {
                let move = ComputerPlayer.move(in: match)
                result = move.result
                while !isBoardOpen { try await Task.sleep(for: .seconds(0.05)) }
                try await pause(0.8)
                withMotion { choice = move }
                try await pause(1.4)
                try await Announcer.shared.finish()
                play(move)
            }
        } catch {} // Cancelled.
    }

    /// Time to look, which only counts while the table can be seen. With Reduce Motion there is less to follow, so it is shorter.
    private func pause(_ seconds: Double) async throws {
        repeat {
            try await Task.sleep(for: .seconds(UIAccessibility.isReduceMotionEnabled ? seconds * 0.6 : seconds))
        } while throwing.isCovered()
    }

    /// Every station of a move, with the one it begins at. New pieces come from the start.
    static func way(_ move: Match.Move) -> [Station] { [move.from ?? .start] + move.path }

    // MARK: Private

    private func play(_ move: Match.Move) {
        isMoving = true
        choice = nil
        if !move.captured.isEmpty { captureCount += 1 }
        if !isComputerTurn {
            Usage.shared.log(.pieceMove(move.result, pieces: move.pieces.count, captured: move.captured.count, isHome: move.finishes))
        }
        trail = Self.way(move).prefix(1).map(\.self)
        var next = match
        next.play(move)
        // Confirmed is confirmed, even if the app is killed while the pieces walk.
        save(next)
        if case .over(let winner) = next.phase {
            Usage.shared.log(.matchEnd(settings, wonByComputer: settings.sides[winner].isComputer, throwCount: throwCount,
                                       captureCount: captureCount, wasResumed: wasResumed))
        }
        Task {
            for station in move.path where !UIAccessibility.isReduceMotionEnabled {
                withAnimation(.easeInOut(duration: 0.18)) {
                    walk = (move.pieces, station)
                    trail.append(station)
                }
                try? await Task.sleep(for: .seconds(0.22))
            }
            let before = match
            trail = Self.way(move)
            withMotion {
                match = next
                walk = nil
            }
            let lostResults = before.unused.count > 1 && match.side != before.side
            GameFeedback.shared.play(match.phase == .over(winner: before.side) ? .win : move.captured.isEmpty ? .piecePlaced : .capture, for: throwing)
            news = !move.captured.isEmpty ? .captured : lostResults ? .passed : nil
            if match.phase == .throwing {
                // Let the players see where everything ended up.
                try? await Task.sleep(for: .seconds(0.7))
                withMotion { isBoardOpen = false }
            }
            isMoving = false
            prepareNextStep()
        }
    }

    private func save(_ match: Match, firstPair: [YutStick] = []) {
        saved.match = match
        saved.firstPair = firstPair
        records.save(saved)
    }

    private func prepareNextStep() {
        throwing.acceptsThrows = match.phase == .throwing && !isComputerTurn
        step += 1
        // The computer picks both itself, in `takeComputerStep`.
        if !isComputerTurn, let next = match.legalMoves.first?.result { use(next) } else { (result, choice) = (nil, nil) }
    }
}

extension Match {
    /// Of all sides together.
    var piecesHome: Int { sides.reduce(0) { $0 + finishedCount(of: $1) } }
}

extension Animal {
    var name: String {
        switch self {
        case .tiger: String(localized: "호랑이")
        case .magpie: String(localized: "까치")
        case .rabbit: String(localized: "토끼")
        case .turtle: String(localized: "거북")
        }
    }
}

#if DEBUG
extension SavedMatch {
    /// The match after the results in `-playResults "geol backDo gae"`, always playing the first
    /// legal move, so that tests and screenshots can start late in a match. Results after a "|"
    /// are left to be used on the screen. `-sides 3 -pieces 2 -noBackDo YES -computerSides "0 1"` change the settings.
    /// For positions that take too many results to reach, the environment variable `match` can be
    /// a whole `Match` as it is saved. Nil without either.
    static var staged: SavedMatch? {
        let defaults = UserDefaults.standard
        if let text = ProcessInfo.processInfo.environment["match"] {
            let match = try! JSONDecoder().decode(Match.self, from: Data(text.utf8))
            var settings = MatchSettings()
            (settings.sideCount, settings.piecesPerSide, settings.usesBackDo) = (match.sides.count, match.piecesPerSide, match.usesBackDo)
            return SavedMatch(settings: settings, match: match)
        }
        guard let script = defaults.string(forKey: "playResults") else { return nil }
        var settings = MatchSettings()
        if defaults.integer(forKey: "sides") > 0 { settings.sideCount = defaults.integer(forKey: "sides") }
        if defaults.integer(forKey: "pieces") > 0 { settings.piecesPerSide = defaults.integer(forKey: "pieces") }
        settings.usesBackDo = !defaults.bool(forKey: "noBackDo")
        for side in (defaults.string(forKey: "computerSides") ?? "").split(separator: " ") { settings.setComputer(true, ofSide: Int(side)!) }
        var match = Match(settings)
        for (i, part) in script.split(separator: "|", omittingEmptySubsequences: false).enumerated() {
            for name in part.split(separator: " ") {
                guard let result = YutResult(rawValue: String(name)) else { fatalError("no result \(name)") }
                match.record(result)
                while i == 0, let move = match.legalMoves.first { match.play(move) }
            }
        }
        return SavedMatch(settings: settings, match: match)
    }
}
#endif
