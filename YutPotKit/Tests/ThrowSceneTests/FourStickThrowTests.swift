import RealityKit
import Testing
import ThrowDetection
import ThrowLab
import ThrowScene
import YutnoriRules

/// A fortune throws all four sticks at once.
@MainActor
@Suite(.serialized) struct FourStickThrowTests {
    @Test(arguments: [("gentle", Throw(peakG: 1.8, peakSpin: 3)), ("hard", Throw(peakG: 12, peakSpin: 30))])
    func theyComeToRestInThePictureAndGiveEveryDigit(name: String, input: Throw) throws {
        let report = try ThrowLab.run(input, throws: 200, seed: 5, tracksReach: true) { ThrowLab.yutSticks(4) }
        #expect(report.faces.count == 200, "every throw comes to rest")
        #expect(report.reach.x <= 1 && report.reach.y > -1.1 && report.reach.z < 0.9)
        let digits = report.faces.map { faces in
            YutResult(faces.map { YutStick(isFlatUp: $0 == YutStickObject.flatFace, isMarked: false) }).fortuneDigit
        }
        #expect(Set(digits) == [1, 2, 3, 4], "all 64 fortunes can come up")
    }
    /// Balanced apart from the pairs of a match, because four knock into each other.
    @Test(arguments: [("gentle", Throw(peakG: 1.8, peakSpin: 3)), ("hard", Throw(peakG: 12, peakSpin: 30))])
    func theDistributionIsThatOfAMatch(name: String, input: Throw) throws {
        let (results, _) = try ThrowLab.yutAtOnce(input, tosses: 1500, seed: 11)
        for target in ThrowLab.targets {
            let measured = ThrowLab.percent(target.results, in: results)
            #expect(abs(measured - target.percent) < 3, "\(name) \(target.name): \(measured)% for \(target.percent)%")
        }
    }
}
