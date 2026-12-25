/// What a side plays with. Saved by name, so the names must stay.
public enum Animal: String, CaseIterable, Codable, Sendable {
    case tiger, magpie, rabbit, turtle
}

/// What is agreed on before a match. The defaults are ready to play.
public struct MatchSettings: Equatable, Sendable {
    public struct Side: Hashable, Codable, Sendable {
        public fileprivate(set) var animal: Animal
        /// Played by the computer rather than a person.
        public fileprivate(set) var isComputer = false
    }

    public static let pieceCounts = [4, 2]

    /// In the order they throw. No two have the same animal.
    public private(set) var sides = [Side(animal: .tiger), Side(animal: .magpie)]
    /// One of `pieceCounts`; two make a quick match.
    public var piecesPerSide = 4
    public var usesBackDo = true

    public init() {}

    /// Sides are added at the end with an animal nobody has, and removed from the end.
    public var sideCount: Int {
        get { sides.count }
        set {
            precondition(Match.sideCounts.contains(newValue), "no such match")
            sides = Array(sides.prefix(newValue))
            while sides.count < newValue {
                sides.append(Side(animal: Animal.allCases.first { animal in !sides.contains { $0.animal == animal } }!))
            }
        }
    }

    /// Gives a side an animal. A side that already had it gets this side's animal instead.
    public mutating func setAnimal(_ animal: Animal, ofSide side: Int) {
        if let other = sides.firstIndex(where: { $0.animal == animal }) { sides[other].animal = sides[side].animal }
        sides[side].animal = animal
    }

    /// One person first, and the computer on every other side.
    public var isAlone: Bool { !sides[0].isComputer && sides.dropFirst().allSatisfy(\.isComputer) }

    /// - Parameter isAlone: whether the computer plays every side but the first, or none.
    public mutating func seat(alone isAlone: Bool) {
        for side in sides.indices { sides[side].isComputer = isAlone && side > 0 }
    }

    /// For somebody who opens the game for the first time, most likely alone.
    public static var forNewcomers: MatchSettings {
        var settings = MatchSettings()
        settings.seat(alone: true)
        return settings
    }

    public mutating func setComputer(_ isComputer: Bool, ofSide side: Int) { sides[side].isComputer = isComputer }
}

extension MatchSettings.Side {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        animal = try values.decode(Animal.self, forKey: .animal)
        // Files from before there was a computer do not say.
        isComputer = try values.decodeIfPresent(Bool.self, forKey: .isComputer) ?? false
    }
}

extension MatchSettings: Codable {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        sides = try values.decode([Side].self, forKey: .sides)
        piecesPerSide = try values.decode(Int.self, forKey: .piecesPerSide)
        usesBackDo = try values.decode(Bool.self, forKey: .usesBackDo)
        guard Match.sideCounts.contains(sides.count), Set(sides.map(\.animal)).count == sides.count,
              Self.pieceCounts.contains(piecesPerSide) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "no such match"))
        }
    }
}

extension Match {
    public init(_ settings: MatchSettings) {
        self.init(sideCount: settings.sideCount, piecesPerSide: settings.piecesPerSide, usesBackDo: settings.usesBackDo)
    }
}
