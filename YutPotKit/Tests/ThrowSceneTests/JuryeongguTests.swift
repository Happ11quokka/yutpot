import Foundation
import RealityKit
import Testing
import ThrowDetection
import ThrowLab
@testable import ThrowScene
import simd

/// Silla's die with fourteen faces.
@MainActor
@Suite(.serialized) struct JuryeongguTests {
    private static let shape = ThrowLab.shapes.juryeonggu

    // MARK: Words

    private static let project = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized

    /// What the research found: usual reading and meaning, whether scholars read it in different ways, and
    /// whether the app asks for something else, because the original is about drinking or hitting.
    private static let table: [(hanja: String, reading: String, meaning: String, isDisputed: Bool, isChanged: Bool)] = [
        ("禁聲作舞", "금성작무", "소리 없이 춤추기", isDisputed: false, isChanged: false),
        ("衆人打鼻", "중인타비", "여러 사람이 코 때리기", isDisputed: true, isChanged: true),
        ("飮盡大笑", "음진대소", "잔을 비우고 크게 웃기", isDisputed: false, isChanged: true),
        ("三盞一去", "삼잔일거", "한 번에 석 잔", isDisputed: true, isChanged: true),
        ("有犯空過", "유범공과", "덤벼도 가만히 있기", isDisputed: true, isChanged: false),
        ("自唱自飮", "자창자음", "혼자 노래하고 마시기", isDisputed: false, isChanged: true),
        ("曲臂則盡", "곡비즉진", "팔을 구부려 다 마시기", isDisputed: false, isChanged: true),
        ("弄面孔過", "농면공과", "얼굴을 간질여도 참기", isDisputed: true, isChanged: false),
        ("任意請歌", "임의청가", "누구에게나 노래 청하기", isDisputed: false, isChanged: false),
        ("月鏡一曲", "월경일곡", "‘월경’ 한 곡 부르기", isDisputed: true, isChanged: false),
        ("空詠詩過", "공영시과", "시 한 수 읊기", isDisputed: false, isChanged: false),
        ("兩盞則放", "양잔즉방", "두 잔이면 쏟아버리기", isDisputed: true, isChanged: true),
        ("醜物莫放", "추물막방", "더러운 것을 버리지 않기", isDisputed: true, isChanged: false),
        ("自唱怪來晩", "자창괴래만", "‘괴래만’ 부르기", isDisputed: true, isChanged: false),
    ]

    private struct Catalog: Decodable {
        struct Entry: Decodable { let localizations: [String: Localization]? }
        struct Localization: Decodable { let stringUnit: Unit }
        struct Unit: Decodable { let value: String }
        let strings: [String: Entry]

        subscript(face: Int, part: String) -> String? { strings["\(face).\(part)"]?.localizations?["ko"]?.stringUnit.value }
    }

    @Test func everyFaceSaysWhatTheResearchFound() throws {
        let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: Self.project.appending(path: "YutPot/Toolbox/Juryeonggu.xcstrings")))
        #expect(Self.table.count == 14)
        #expect(Set(Self.shape.faces.map(\.hanja)) == Set(Self.table.map(\.hanja)))
        for face in Self.shape.faces {
            let row = try #require(Self.table.first { $0.hanja == face.hanja })
            #expect(face.reading == row.reading)
            #expect(catalog[face.face, "meaning"] == row.meaning)
            #expect((catalog[face.face, "dispute"] != nil) == row.isDisputed, "\(face.hanja)")
            // Drinking and hitting have been changed, and that is said.
            #expect((catalog[face.face, "origin"] != nil) == row.isChanged, "\(face.hanja)")
            let forfeit = try #require(catalog[face.face, "forfeit"])
            for word in ["술 ", "술을", "때리", "맞기"] { #expect(!forfeit.contains(word), "\(forfeit)") }
        }
    }

    // MARK: Layout

    private static func face(_ hanja: String) throws -> ObjectShapes.Juryeonggu.Face {
        try #require(shape.faces.first { $0.hanja == hanja }, "\(hanja)")
    }

    /// Follows from the net in Kim Taehwan (2006), fig. 3. The pairs of hexagons in his text are pairs in
    /// meaning, not opposite faces.
    @Test(arguments: [("衆人打鼻", "飮盡大笑"), ("三盞一去", "自唱自飮"), ("有犯空過", "禁聲作舞"), ("空詠詩過", "兩盞則放"),
                      ("曲臂則盡", "弄面孔過"), ("月鏡一曲", "醜物莫放"), ("自唱怪來晩", "任意請歌")])
    func oppositeFacesAreThoseOfTheOriginal(one: String, other: String) throws {
        #expect(try length(Self.face(one).normal + Self.face(other).normal) < 0.001)
    }

    /// The eight faces around each of the two the others stand on, clockwise from the top of the writing as
    /// seen from outside. A mirror image has the same opposite faces but fails here.
    @Test(arguments: [
        ("衆人打鼻", ["禁聲作舞", "空詠詩過", "三盞一去", "自唱怪來晩", "有犯空過", "月鏡一曲", "自唱自飮", "曲臂則盡"]),
        ("飮盡大笑", ["有犯空過", "弄面孔過", "三盞一去", "醜物莫放", "禁聲作舞", "任意請歌", "自唱自飮", "兩盞則放"]),
    ])
    func theNeighboursAreNotMirrored(middle: String, around: [String]) throws {
        let middle = try Self.face(middle), right = cross(middle.up, middle.normal)
        for (i, hanja) in around.enumerated() {
            let angle = Float(i) * .pi / 4, normal = try Self.face(hanja).normal
            let direction = normalize(SIMD2(dot(normal, right), dot(normal, middle.up)))
            #expect(length(direction - SIMD2(sin(angle), cos(angle))) < 0.001, "\(hanja)")
        }
    }

    /// As in the photograph of the original, with 曲臂則盡 upright in front.
    @Test func itLooksLikeThePhotographOfTheOriginal() throws {
        let front = try Self.face("曲臂則盡"), right = cross(front.up, front.normal)
        #expect(try dot(Self.face("禁聲作舞").normal, right) > 0.5)
        #expect(try dot(Self.face("自唱自飮").normal, right) < -0.5)
        let above = try Self.face("任意請歌")
        #expect(dot(above.normal, front.up) > 0.5 && dot(above.up, front.normal) > 0.5, "upside down above it")
    }

    @Test func theWritingStandsOnOneOfTwoFaces() throws {
        for (base, standing) in [("衆人打鼻", ["三盞一去", "自唱自飮", "空詠詩過", "曲臂則盡", "月鏡一曲", "自唱怪來晩"]),
                                 ("飮盡大笑", ["有犯空過", "禁聲作舞", "醜物莫放", "任意請歌", "弄面孔過", "兩盞則放"])] {
            let down = try Self.face(base).normal
            for face in try standing.map(Self.face) {
                #expect(abs(dot(face.up, face.normal)) < 0.001)
                #expect(length(normalize(down - face.normal * dot(down, face.normal)) + face.up) < 0.001, "\(face.hanja)")
            }
        }
    }

    // MARK: Shape

    @Test func itHasSixSquaresAndEightHexagons() {
        let hull = Self.shape.collisionPoints
        for face in Self.shape.faces {
            let far = hull.map { dot($0, face.normal) }.max()!
            #expect(hull.count { far - dot($0, face.normal) < 0.0001 } == (face.face <= 6 ? 4 : 6))
        }
    }

    /// The corners are cut a little deeper than on the model, to be fair. Too little to see: a millimetre is
    /// about a third of a point on the screen.
    @Test func theCollisionShapeStaysWithinAMillimetreOfTheModel() async throws {
        let model = try await Entity(contentsOf: ThrowLab.models.appending(path: "juryeonggu.usdz"))
        let seen = model.visualBounds(relativeTo: nil), hull = Self.shape.collisionPoints.map(JuryeongguObject.trimmed)
        #expect(length(seen.max - hull.reduce(hull[0], simd_max)) < 0.0005)
        for face in Self.shape.faces {
            let measured = dot(face.center, face.normal), collides = hull.map { dot($0, face.normal) }.max()!
            #expect(abs(measured - collides) < 0.001)
        }
    }

    // MARK: Throws

    @Test func theFaceReadIsTheOneOnTopAndIsTurnedToTheCamera() throws {
        let renderer = try RealityRenderer(), table = ThrowTable(bounds: .mat, random: Seeded(9))
        renderer.entities.append(table.root)
        for _ in 0..<4 {
            let object = JuryeongguObject.make(Self.shape, model: Entity())
            table.throwObjects([object], with: .button, from: .dice)
            var result: Int?
            for _ in 0..<1200 where result == nil {
                try renderer.update(1.0 / 60)
                result = table.update(deltaTime: 1.0 / 60)?.first
            }
            let index = try #require(result), face = Self.shape.faces[index]
            #expect(object.entity.orientation.act(face.normal).y > 0.98)

            table.show(object, face: index, top: face.up, scale: 2)
            for _ in 0..<60 { try renderer.update(1.0 / 60) }
            let toCamera = normalize(ThrowView.position - object.entity.position)
            #expect(dot(object.entity.orientation.act(face.normal), toCamera) > 0.999)
            let middle = ThrowView.project(object.entity.position), top = ThrowView.project(object.entity.position + object.entity.orientation.act(face.up) * 0.1)
            #expect(abs(top.x - middle.x) < 0.01 && top.y > middle.y, "the writing is upright")
            object.entity.removeFromParent()
        }
    }

    @Test func itStaysOnTheMat() throws {
        let report = try ThrowLab.juryeonggu(Throw(peakG: 12, peakSpin: 30), throws: 300, seed: 5, tracksReach: true)
        #expect(report.faces.count == 300 && report.spread < ThrowView.matSize / 2)
        #expect(report.reach.x <= 1 && report.reach.y > -0.95 && report.reach.z < 0.95, "\(report.reach)")
    }

    /// 3000 throws put the sampling error of a face at 0.5 points, a sixth of the 3 allowed. The chi-square
    /// limit is the one a fair die passes 999 times in 1000; the squares coming up 1.45 times as often as
    /// the hexagons, as they did with the shape as measured, would be far above it.
    @Test(arguments: DiceThrowTests.throwsByName)
    func everyFaceComesUpEquallyOften(name: String, input: Throw) throws {
        let report = try ThrowLab.juryeonggu(input, throws: 3000, seed: 11)
        #expect(report.faces.count == 3000, "every throw comes to rest")
        let counts = report.counts(of: 14)
        for (face, times) in counts.enumerated() {
            let percent = 100 * Double(times) / 3000
            #expect(times > 0 && abs(percent - 100 / 14) < 3, "\(name) \(Self.shape.faces[face].hanja): \(percent)%")
        }
        #expect(ThrowLab.chiSquare(counts) < 34.5, "\(name): \(counts)")
    }
}
