import Testing
import YutnoriRules

@Suite struct YutResultTests {
    private func sticks(_ faces: String) -> [YutStick] {
        // F flat up, R round up; lower case is the marked stick.
        faces.map { YutStick(isFlatUp: $0.lowercased() == "f", isMarked: $0.isLowercase) }
    }

    @Test(arguments: [
        ("RRRr", YutResult.mo, 5), ("FRRr", .do, 1), ("FFRr", .gae, 2), ("FRRf", .gae, 2),
        ("FFFr", .geol, 3), ("FFRf", .geol, 3), ("FFFf", .yut, 4), ("RRRf", .backDo, -1),
    ])
    func countsFlatFaces(faces: String, result: YutResult, steps: Int) {
        #expect(YutResult(sticks(faces)) == result)
        #expect(result.steps == steps)
    }

    @Test func fourSticksComeFromTwoPairs() {
        var toss = YutToss()
        #expect(toss.result == nil)
        toss.add(sticks("Ff"))
        #expect(toss.sticks.count == 2 && toss.result == nil)
        toss.add(sticks("RR"))
        #expect(toss.result == .gae)
        // The next pair starts a new toss instead of making six sticks.
        toss.add(sticks("Rr"))
        #expect(toss.sticks.count == 2 && toss.result == nil)
    }
}
