import Foundation
import YutnoriRules

/// Everything needed to go on with a match.
public struct SavedMatch: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let settings: MatchSettings
    public var match: Match
    /// The first two sticks of a throw whose other two are still to come, otherwise empty.
    public var firstPair: [YutStick]

    /// - Parameter match: Defaults to the beginning.
    public init(settings: MatchSettings, match: Match? = nil, firstPair: [YutStick] = []) {
        id = UUID()
        self.settings = settings
        self.match = match ?? Match(settings)
        self.firstPair = firstPair
    }
}

extension SavedMatch: Codable {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        settings = try values.decode(MatchSettings.self, forKey: .settings)
        match = try values.decode(Match.self, forKey: .match)
        firstPair = try values.decode([YutStick].self, forKey: .firstPair)
        guard match.sides.count == settings.sideCount, match.piecesPerSide == settings.piecesPerSide,
              firstPair.isEmpty || (firstPair.count == 2 && match.phase == .throwing) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "the parts do not fit"))
        }
    }
}

/// A match that was played to the end.
public struct FinishedMatch: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let date: Date
    public let settings: MatchSettings
    /// Index into the sides.
    public let winner: Int

    public var winningSide: MatchSettings.Side { settings.sides[winner] }
}

extension FinishedMatch: Codable {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        date = try values.decode(Date.self, forKey: .date)
        settings = try values.decode(MatchSettings.self, forKey: .settings)
        winner = try values.decode(Int.self, forKey: .winner)
        guard settings.sides.indices.contains(winner) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "no such winner"))
        }
    }
}
