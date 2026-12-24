/// One yut stick at rest.
public struct YutStick: Equatable, Codable, Sendable {
    /// The flat side faces up.
    public var isFlatUp: Bool
    /// The one stick that turns a do into a back-do.
    public var isMarked: Bool

    public init(isFlatUp: Bool, isMarked: Bool) {
        self.isFlatUp = isFlatUp
        self.isMarked = isMarked
    }
}

/// 도, 개, 걸, 윷, 모 and 빽도. Saved by name, so the names must stay.
public enum YutResult: String, Codable, Equatable, Hashable, CaseIterable, Sendable {
    case backDo, `do`, gae, geol, yut, mo

    /// Reads four sticks at rest.
    public init(_ sticks: [YutStick]) {
        precondition(sticks.count == 4, "yut is read from four sticks")
        let flat = sticks.filter(\.isFlatUp)
        switch flat.count {
        case 0: self = .mo
        case 1: self = flat[0].isMarked ? .backDo : .do
        case 2: self = .gae
        case 3: self = .geol
        default: self = .yut
        }
    }

    /// How far a piece moves; -1 is one step back.
    public var steps: Int {
        switch self {
        case .backDo: -1
        case .do: 1
        case .gae: 2
        case .geol: 3
        case .yut: 4
        case .mo: 5
        }
    }
}

/// Four sticks, thrown two at a time in a match and all at once for a fortune.
public struct YutToss: Equatable, Sendable {
    public private(set) var sticks: [YutStick] = []

    public init() {}

    /// Adds what was thrown together: a pair or all four. After a finished toss it starts the next one.
    public mutating func add(_ thrown: [YutStick]) {
        if result != nil { sticks = [] }
        precondition(thrown.count == 2 || thrown.count == 4 && sticks.isEmpty, "sticks are thrown in pairs or all four")
        sticks += thrown
    }

    /// Nil until all four are down.
    public var result: YutResult? { sticks.count == 4 ? YutResult(sticks) : nil }
}
