import RealityKit
import Testing
import ThrowDetection
import ThrowLab
@testable import ThrowScene
import simd

@MainActor
@Suite(.serialized) struct YutThrowTests {
    nonisolated static let gentle = Throw(peakG: 1.8, peakSpin: 3), hard = Throw(peakG: 12, peakSpin: 30)

    /// A table in a scene without a screen, stepped like the app does.
    @MainActor private final class Stage {
        let renderer: RealityRenderer
        let table = ThrowTable(random: Seeded(1))
        init() throws {
            renderer = try RealityRenderer()
            renderer.entities.append(table.root)
        }
        func settle(within seconds: Double = 20) throws -> [Int]? {
            for _ in 0..<Int(seconds * 60) {
                try renderer.update(1.0 / 60)
                if let faces = table.update(deltaTime: 1.0 / 60) { return faces }
            }
            return nil
        }
        func pair() -> [ThrownObject] {
            ThrowLab.yutSticks(2)
        }
    }

    private func flatPointsUp(_ stick: ThrownObject) -> Bool {
        stick.entity.orientation.act(ThrowLab.shapes.yutStick.flatNormal).y > 0
    }

    @Test func theResultIsHowTheSticksLie() throws {
        let stage = try Stage()
        for _ in 0..<5 {
            let sticks = stage.pair()
            stage.table.throwObjects(sticks, with: .button)
            let faces = try #require(try stage.settle())
            #expect(faces.map { $0 == YutStickObject.flatFace } == sticks.map(flatPointsUp))
            #expect(stage.table.update(deltaTime: 1) == nil, "a result is reported once")
            sticks.forEach { $0.entity.removeFromParent() }
        }
    }

    @Test(arguments: [[0, 0], [0, 1], [1, 0], [1, 1]])
    func laidSticksShowTheirFacesAndStayThatWay(faces: [Int]) throws {
        let stage = try Stage(), sticks = stage.pair()
        stage.table.lay(sticks, showing: faces)
        for _ in 0..<120 { try stage.renderer.update(1.0 / 60) }
        #expect(sticks.map { $0.faceUp(relativeTo: stage.table.root) } == faces)
        #expect(stage.table.update(deltaTime: 1) == nil, "this is not a throw")
    }

    @Test func piledSticksFallAgain() throws {
        let stage = try Stage(), sticks = stage.pair()
        stage.table.throwObjects(sticks, with: .button)
        for (i, stick) in sticks.enumerated() {
            stick.entity.position = [0, 0.02 + Float(i) * 0.035, 0]
            stick.entity.orientation = simd_quatf(angle: Float(i) * .pi / 2, axis: [0, 1, 0]) * simd_quatf(angle: .pi, axis: [1, 0, 0])
            stick.entity.components.set(PhysicsMotionComponent())
        }
        #expect(try stage.settle() != nil)
        #expect(stage.table.nudges > 0)
        #expect(sticks.allSatisfy { $0.entity.position.y < 0.03 }, "both lie on the floor")
    }

    @Test func aStickOnEndDoesNotStayThere() throws {
        let stage = try Stage(), stick = ThrowLab.yutSticks(1)[0]
        stage.table.throwObjects([stick], with: .button)
        stick.entity.position = [0, ThrowLab.shapes.yutStick.size.x * YutStickObject.scale.x / 2 + 0.001, 0]
        stick.entity.orientation = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
        stick.entity.components.set(PhysicsMotionComponent())
        #expect(try stage.settle() != nil)
        #expect(stick.entity.position.y < 0.03)
    }

    /// Something shakes a stick for as long as `disturb` lasts, so it never lies still by itself.
    private func settle(_ stage: Stage, _ sticks: [ThrownObject], disturb seconds: Double, _ disturb: (ThrownObject) -> Void) throws -> (faces: [Int], time: Double)? {
        stage.table.throwObjects(sticks, with: .button)
        for i in 0..<60 * 60 {
            let time = Double(i) / 60
            try stage.renderer.update(1.0 / 60)
            if time < seconds { disturb(sticks[0]) }
            if let faces = stage.table.update(deltaTime: 1.0 / 60) { return (faces, time) }
        }
        return nil
    }

    @Test func aStickThatNeverSettlesIsPushedAndSettles() throws {
        let stage = try Stage(), sticks = stage.pair()
        // Slides along for ever, until it is pushed.
        var pushes = 0
        let end = try #require(try settle(stage, sticks, disturb: 60) { stick in
            if stage.table.nudges > 0 { pushes += 1 } else { stick.entity.components.set(PhysicsMotionComponent(linearVelocity: [0.1, 0, 0])) }
        })
        #expect(pushes > 0 && end.time > 4 && end.time < 14)
        #expect(end.faces.map { $0 == YutStickObject.flatFace } == sticks.map(flatPointsUp))
    }

    @Test func aStickThatFellOutOfTheWorldIsThrownAgain() throws {
        let stage = try Stage(), sticks = stage.pair()
        var isOut = false
        let end = try #require(try settle(stage, sticks, disturb: 1) { stick in
            if !isOut { stick.entity.position = [0, -50, 0] }
            isOut = true
        })
        #expect(end.time < 25)
        #expect(end.faces.map { $0 == YutStickObject.flatFace } == sticks.map(flatPointsUp), "read from how it lies, not chosen")
        #expect(sticks.allSatisfy { abs($0.entity.position.y) < 0.03 && abs($0.entity.position.x) < 1 })
    }

    @Test func pushingAndThrowingGoOnForAsLongAsItTakes() throws {
        let stage = try Stage(), sticks = stage.pair()
        let end = try #require(try settle(stage, sticks, disturb: 35) { $0.entity.components.set(PhysicsMotionComponent(linearVelocity: [0, 0.5, 0])) })
        #expect(end.time > 35 && end.faces.map { $0 == YutStickObject.flatFace } == sticks.map(flatPointsUp))
    }

    /// What people see and what the physics reads must be the same thing.
    @Test(arguments: ["yut-stick", "yut-stick-back"])
    func theModelMatchesItsCollisionShape(name: String) async throws {
        let shape = ThrowLab.shapes.yutStick
        let model = try await Entity(contentsOf: ThrowLab.models.appending(path: name + ".usdz"))
        let seen = model.visualBounds(relativeTo: nil)
        let low = shape.collisionPoints.reduce(shape.collisionPoints[0], min), high = shape.collisionPoints.reduce(shape.collisionPoints[0], max)
        #expect(length(seen.min - low) < 0.001 && length(seen.max - high) < 0.001)
        // The flat side is where the shape says: far more of the surface lies on that plane than on the opposite one.
        let points = vertices(of: model)
        let onFlat = points.count { abs(dot($0, shape.flatNormal) - shape.size.y / 2) < 0.0003 }
        let onRound = points.count { abs(dot($0, shape.roundNormal) - shape.size.y / 2) < 0.0003 }
        #expect(onFlat > 5 * onRound, "\(onFlat) points on the flat side, \(onRound) on the round")
    }

    private func vertices(of entity: Entity) -> [SIMD3<Float>] {
        let own = (entity.components[ModelComponent.self]?.mesh.contents.models).map { $0.flatMap(\.parts).flatMap { $0.positions.elements } } ?? []
        let transform = entity.transformMatrix(relativeTo: nil)
        return own.map { let p = transform * SIMD4($0, 1); return [p.x, p.y, p.z] } + entity.children.flatMap(vertices)
    }

    @Test func impactsComeFromTheSimulation() throws {
        let stage = try Stage(), stick = ThrowLab.yutSticks(1)[0]
        var heard: [(time: Double, impact: Impact)] = [], time = 0.0
        stage.table.onImpact = { heard.append((time, $0)) }
        func drop(from height: Float) throws -> Impact {
            heard = []
            time = 0
            stage.table.throwObjects([stick], with: .button)
            stick.entity.position = [0, height, 0]
            stick.entity.components.set(PhysicsMotionComponent())
            while time < 4, stage.table.update(deltaTime: 1.0 / 60) == nil {
                try stage.renderer.update(1.0 / 60)
                time += 1.0 / 60
            }
            #expect(!heard.isEmpty && heard.count < 12, "a few knocks, not one for every step")
            // Falling from h takes sqrt(2h/g); the stick on edge reaches 3 cm below its centre.
            let fall = Double(sqrt(2 * (height - 0.03) / 9.81))
            #expect(abs(heard[0].time - fall) < 0.05, "heard at \(heard[0].time), landed at \(fall)")
            #expect(heard.allSatisfy { $0.impact.kind == .floor })
            return heard[0].impact
        }
        let low = try drop(from: 0.1), high = try drop(from: 0.6)
        #expect(high.strength > low.strength * 1.5)
    }

    @Test func setAsideSticksKeepTheirFaces() throws {
        let stage = try Stage(), sticks = stage.pair()
        stage.table.throwObjects(sticks, with: .button)
        _ = try #require(try stage.settle())
        let before = sticks.map(flatPointsUp)
        stage.table.setAside(sticks)
        for _ in 0..<60 { try stage.renderer.update(1.0 / 60) }
        #expect(sticks.map(flatPointsUp) == before)
        for corner in sticks.flatMap({ $0.outline(relativeTo: stage.table.root) }) {
            let p = ThrowView.project(corner)
            #expect(abs(p.x) < 1 && p.y > ThrowView.playArea.top && p.y < 1.3)
        }
    }

    @Test func nothingLeavesThePicture() throws {
        let report = try ThrowLab.run(Self.hard, throws: 300, seed: 7, tracksReach: true, make: { ThrowLab.yutSticks(2) })
        #expect(report.faces.count == 300, "every throw comes to rest")
        #expect(report.reach.x <= 1, "\(report.reach)")
        // The shortest iPhone shows ±1.78; the rest is for the result and the button.
        #expect(report.reach.y > -0.95 && report.reach.z < 0.95, "\(report.reach)")
    }

    /// 1500 tosses put the sampling error at about 1.2 points, well inside the 3 allowed.
    @Test(arguments: [("gentle", gentle), ("hard", hard)])
    func theDistributionIsTheTargetHoweverHardTheThrow(name: String, input: Throw) throws {
        let (results, _) = try ThrowLab.yut(input, tosses: 1500, seed: 11)
        #expect(results.count == 1500)
        for target in ThrowLab.targets {
            let measured = ThrowLab.percent(target.results, in: results)
            #expect(abs(measured - target.percent) < 3, "\(name) \(target.name): \(measured)% for \(target.percent)%")
        }
    }
}
