import Foundation
import Observation
import RealityKit
import Signals
import SwiftUI
import ThrowDetection
import ThrowScene
import YutnoriRules

/// Two sticks at a time, and after two rounds a result.
/// A fortune throws all four at once, so one round is enough.
@Observable
final class YutThrowModel: Thrower {
    private(set) var toss = YutToss()
    let throwsAllAtOnce: Bool

    /// Every stick still on the table.
    @ObservationIgnored private var sticks: [ThrownObject] = []

    init(input: ThrowInput = .shared, throwsAllAtOnce: Bool = false, place: UsageEvent.Place = .yut) {
        self.throwsAllAtOnce = throwsAllAtOnce
        super.init(input: input, table: ThrowTable(), material: .yut, place: place)
        // Ready to be picked up. Seeing them also puts their models on the graphics chip before the first throw.
        sticks = (0..<4).map { YutSticks.make(isMarked: $0 == 1) }
        table.lay(sticks, showing: [1, 0, 1, 0], gap: 0.2)
    }

    /// Lays out the first two sticks of a throw that was left half done, so the next pair completes it.
    func resume(after pair: [YutStick]) {
        toss = YutToss()
        toss.add(pair)
        sticks.forEach { $0.entity.removeFromParent() }
        sticks = pair.map { YutSticks.make(isMarked: $0.isMarked) }
        table.lay(sticks, showing: pair.map { $0.isFlatUp ? YutStickObject.flatFace : 1 - YutStickObject.flatFace })
    }

    override var isHalfDone: Bool { toss.sticks.count == 2 }

    override var title: LocalizedStringResource {
        if let result = toss.result { return result.name }
        guard isHalfDone else { return "윷 던지기" }
        let flatCount = toss.sticks.count(where: \.isFlatUp)
        return "첫 번째, \(flatCount == 0 ? String(localized: "모두 둥근 면") : String(localized: "평평한 면 \(flatCount)개"))"
    }

    override func throwObjects(with input: Throw) {
        if sticks.count == 2 {
            table.setAside(sticks)
        } else {
            sticks.forEach { $0.entity.removeFromParent() }
            sticks = []
            toss = YutToss()
        }
        let count = throwsAllAtOnce ? 4 : 2, isFirst = sticks.isEmpty
        let thrown = (0..<count).map { YutSticks.make(isMarked: isFirst && $0 == 1, thrownWith: count) }
        sticks += thrown
        table.throwObjects(thrown, with: input)
    }

    override func landed(showing faces: [Int]) {
        // The marked stick is the second of the first pair, or of the four.
        let isFirst = sticks.count == 2 || throwsAllAtOnce
        toss.add(faces.enumerated().map { i, face in
            YutStick(isFlatUp: face == YutStickObject.flatFace, isMarked: isFirst && i == 1)
        })
        guard let result = toss.result else { return }
        GameFeedback.shared.play(.settled)
        // What a fortune is made of stays on this iPhone.
        if place != .fortune, !isComputers { Usage.shared.log(.yutResult(result, isMatch: place == .match)) }
    }
}
