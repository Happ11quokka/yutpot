import YutnoriRules

// The board in words, for whoever cannot see it.

extension Station {
    var name: String {
        switch number {
        case 0: String(localized: "station.start", defaultValue: "참먹이")
        case 5: String(localized: "오른쪽 위 모퉁이")
        case 10: String(localized: "왼쪽 위 모퉁이")
        case 15: String(localized: "왼쪽 아래 모퉁이")
        case 22: String(localized: "한가운데 북극성")
        case 20, 21, 25, 26: String(localized: "북극성까지 \((number < 25 ? 22 : 27) - number)칸 남은 지름길")
        case 23, 24: String(localized: "왼쪽 아래 모퉁이까지 \(25 - number)칸 남은 지름길")
        case 27, 28: String(localized: "참먹이까지 \(29 - number)칸 남은 지름길")
        default: String(localized: "바깥 길 \(number)번째 칸")
        }
    }
}

extension MatchModel {
    /// What a move does, from the piece to whoever stands in its way.
    func words(for move: Match.Move) -> String {
        let count = move.pieces.count, goal = move.path.last?.name ?? ""
        var words = if let from = move.from?.name {
            move.finishes ? String(localized: "\(from)에 있던 말 \(count)개가 나요.") : String(localized: "\(from)에 있던 말 \(count)개를 \(goal)에 놓아요.")
        } else {
            String(localized: "새 말을 \(goal)에 놓아요.")
        }
        for more in consequences(of: move) { words += " " + more }
        return words
    }

    func consequences(of move: Match.Move) -> [String] {
        var words: [String] = []
        if !move.captured.isEmpty { words.append(String(localized: "상대 말 \(move.captured.count)개를 잡아요.")) }
        let side = move.pieces[0].side
        if !move.finishes, match.stations(of: side).count(where: { $0 == move.path.last }) > 0, move.from != move.path.last {
            words.append(String(localized: "거기 있는 같은 편 말을 업어요."))
        }
        return words
    }
}
