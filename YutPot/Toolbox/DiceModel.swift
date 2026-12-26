import Foundation
import Observation
import RealityKit
import SwiftUI
import ThrowDetection
import ThrowScene

/// One to six dice, thrown together.
@Observable
final class DiceModel: Thrower {
    static let counts = 1...6
    private static let countKey = "diceCount"

    /// How many are thrown. Remembered, because whoever plays a board game always needs the same.
    var count = DiceModel.savedCount {
        didSet {
            guard count != oldValue else { return }
            UserDefaults.standard.set(count, forKey: Self.countKey)
            layOut()
        }
    }
    /// The last throw, smallest first. Empty before the first one and after `count` changed.
    private(set) var values: [Int] = []
    private(set) var recent = RecentResults<[Int]>()

    @ObservationIgnored private var dice: [ThrownObject] = []

    init(input: ThrowInput = .shared) {
        super.init(input: input, table: ThrowTable(bounds: .mat), material: .die, place: .dice)
        layOut()
    }

    override var title: LocalizedStringResource {
        switch values.count {
        case 0: ToolboxText.throwDice
        case 1: "\(values[0])"
        default: ToolboxText.sum(values.reduce(0, +))
        }
    }

    override func throwObjects(with input: Throw) {
        values = []
        replaceDice()
        table.throwObjects(dice, with: input, from: .dice)
    }

    override func landed(showing faces: [Int]) {
        values = faces.map { ThrownModel.shapes.dice.faces[$0].value }.sorted()
        recent.add(values)
        Usage.shared.log(.diceResult(count: values.count, sum: values.reduce(0, +)))
    }

    /// Ready to be picked up, three to a row.
    private func layOut() {
        values = []
        replaceDice()
        let rows = (count + 2) / 3
        table.lay(dice, showing: dice.indices.map { $0 }, at: dice.indices.map { i in
            let row = i / 3, inRow = min(count - row * 3, 3)
            return [(Float(i % 3) - Float(inRow - 1) / 2) * 0.36, (Float(rows - 1) / 2 - Float(row)) * 0.36]
        })
    }

    private func replaceDice() {
        dice.forEach { $0.entity.removeFromParent() }
        dice = (0..<count).map { _ in Dice.make() }
    }

    private static var savedCount: Int {
        let saved = UserDefaults.standard.integer(forKey: countKey)
        return counts.contains(saved) ? saved : 2
    }
}

/// Dice as they are seen.
enum Dice {
    private static let model = ThrownModel("dice")

    static func make() -> ThrownObject { DieObject.make(ThrownModel.shapes.dice, model: model.copy()) }
}
