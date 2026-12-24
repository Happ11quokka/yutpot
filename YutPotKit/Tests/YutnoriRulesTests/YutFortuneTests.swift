import Foundation
import Testing
import YutnoriRules

@Suite struct YutFortuneTests {
    private static let digits: [YutResult] = [.do, .gae, .geol, .yut]
    private static let all = digits.flatMap { a in digits.flatMap { b in digits.map { YutFortune([a, b, $0])! } } }

    @Test func eachOfThe64CombinationsHasItsOwnFortune() {
        #expect(Set(Self.all.map(\.code)).count == 64)
        #expect(Set(Self.all.map(\.hanja)).count == 64)
        #expect(Self.all.map(\.code) == Self.all.map(\.code).sorted())
    }

    /// Spread over the table, from the text of 京都雜志.
    @Test(arguments: [("111", "兒見慈母"), ("123", "飛蛾撲燈"), ("214", "鳥無羽翰"), ("241", "拜見疎賓"), ("333", "樹花成實"),
                      ("342", "馬無鞭策"), ("411", "父母得子"), ("444", "哥哥得弟")])
    func theOrderIsFirstTossFirst(code: String, hanja: String) {
        #expect(Self.all.first { $0.code == code }?.hanja == hanja)
    }

    @Test func backDoReadsAsDoAndMoAsYut() {
        #expect(YutFortune([.backDo, .mo, .geol])?.hanja == YutFortune([.do, .yut, .geol])?.hanja)
        #expect(YutFortune([.backDo, .mo, .geol])?.code == "143")
    }

    @Test func itTakesThreeTosses() {
        #expect(YutFortune([.do, .do]) == nil)
        #expect(YutFortune([.do, .do, .do, .do]) == nil)
    }

    @Test func aSavedFortuneComesBack() throws {
        let fortune = try #require(YutFortune([.backDo, .mo, .gae]))
        #expect(try JSONDecoder().decode(YutFortune.self, from: JSONEncoder().encode(fortune)) == fortune)
    }

    /// The app's own texts: the old line in plain Korean and a present-day reading.
    @Test func everyFortuneHasBothTexts() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../YutPot/Fortune/Fortune.xcstrings")
        let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: file))
        for part in ["line", "reading"] {
            let texts = Self.all.compactMap { catalog.strings["\($0.code).\(part)"]?.localizations?["ko"]?.stringUnit.value }
            #expect(texts.count == 64 && !texts.contains(""), "\(part)")
            #expect(Set(texts).count == 64, "\(part)")
        }
    }

    private struct Catalog: Decodable {
        struct Entry: Decodable { var localizations: [String: Localization]? }
        struct Localization: Decodable { var stringUnit: Unit }
        struct Unit: Decodable { var value: String }
        var strings: [String: Entry]
    }
}
