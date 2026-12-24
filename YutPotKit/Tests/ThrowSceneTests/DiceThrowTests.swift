import RealityKit
import Testing
import ThrowDetection
import ThrowLab
import ThrowScene
import simd

/// One to six dice thrown at once, as in the toolbox.
@MainActor
@Suite(.serialized) struct DiceThrowTests {
    nonisolated static let throwsByName = [("gentle", Throw(peakG: 1.8, peakSpin: 3)), ("hard", Throw(peakG: 12, peakSpin: 30))]

    @Test func theFacesAreThoseOfADie() {
        let faces = ThrowLab.shapes.dice.faces
        #expect(faces.map(\.value).sorted() == [1, 2, 3, 4, 5, 6])
        for face in faces {
            let opposite = faces.first { dot($0.normal, face.normal) < -0.99 }
            #expect(opposite?.value == 7 - face.value)
        }
    }

    @Test func theResultIsHowTheDiceLie() throws {
        let renderer = try RealityRenderer(), table = ThrowTable(bounds: .mat, random: Seeded(3))
        renderer.entities.append(table.root)
        let shape = ThrowLab.shapes.dice, dice = (0..<6).map { _ in DieObject.make(shape, model: Entity()) }
        table.throwObjects(dice, with: .button, from: .dice)
        var faces: [Int]?
        for _ in 0..<1200 where faces == nil {
            try renderer.update(1.0 / 60)
            faces = table.update(deltaTime: 1.0 / 60)
        }
        for (die, face) in zip(dice, try #require(faces)) {
            #expect(die.entity.orientation.act(shape.faces[face].normal).y > 0.99)
        }
    }

    /// The model's size is that of the collision shape, so a die is seen to lie on the face that is read.
    @Test func theModelMatchesItsCollisionShape() async throws {
        let model = try await Entity(contentsOf: ThrowLab.models.appending(path: "dice.usdz"))
        let seen = model.visualBounds(relativeTo: nil), size = ThrowLab.shapes.dice.size
        #expect(length(seen.extents - size) < 0.0005 && length(seen.center) < 0.0005)
    }

    @Test(arguments: throwsByName)
    func sixDiceComeToRestOnTheMatAndNotOnEachOther(name: String, input: Throw) throws {
        let report = try ThrowLab.dice(6, input, throws: 400, seed: 5, tracksReach: true)
        #expect(report.faces.count == 400, "every throw comes to rest")
        #expect(report.lift < 0.002, "all of them lie on the floor")
        #expect(report.spread < ThrowView.matSize / 2, "\(report.spread)")
        // The shortest iPhone shows ±1.78; the rest is for the result and the button.
        #expect(report.reach.x <= 1 && report.reach.y > -0.95 && report.reach.z < 0.95, "\(report.reach)")
        #expect(report.times.last! < 12, "\(report.times.last!)")
    }

    /// 3000 dice put the sampling error of a face at 0.7 points, so 3 points is more than four times that.
    @Test(arguments: throwsByName, [1, 6])
    func everyFaceComesUpEquallyOften(strength: (name: String, input: Throw), count: Int) throws {
        let report = try ThrowLab.dice(count, strength.input, throws: 3000 / count, seed: 11)
        let counts = report.counts(of: 6), total = counts.reduce(0, +)
        #expect(total == 3000)
        for (face, times) in counts.enumerated() {
            let percent = 100 * Double(times) / Double(total)
            #expect(abs(percent - 100 / 6) < 3, "\(strength.name), \(count) dice, \(face): \(percent)%")
        }
    }
}
