import Foundation
import Testing

/// Every text of the app exists in Korean and in English, with the same blanks to fill in.
struct TranslationTests {
    private static let app = URL(filePath: #filePath).appending(path: "../../../../YutPot").standardizedFileURL
    static let catalogs = ["Localizable", "ThrowInput", "InfoPlist", "Toolbox/Toolbox", "Toolbox/Juryeonggu", "Fortune/Fortune", "Library/Library"]

    @Test(arguments: catalogs) func everythingIsTranslated(_ name: String) throws {
        let data = try Data(contentsOf: Self.app.appending(path: "\(name).xcstrings"))
        let catalog = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(catalog["strings"] as? [String: [String: Any]])
        #expect(!strings.isEmpty)
        for (key, entry) in strings where entry["shouldTranslate"] as? Bool != false {
            #expect(entry["extractionState"] as? String != "stale", "\(key) is not used any more")
            let languages = entry["localizations"] as? [String: Any] ?? [:]
            let korean = Self.texts(in: languages["ko"] ?? []), english = Self.texts(in: languages["en"] ?? [])
            #expect(!korean.isEmpty && !korean.contains(""), "no Korean for \(key)")
            #expect(!english.isEmpty && !english.contains(""), "no English for \(key)")
            #expect(!english.joined().unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) }, "Korean in the English for \(key)")
            // Plurals name their blanks differently; the screen tests show those.
            if english.count == 1, korean.count == 1 { #expect(Self.blanks(korean[0]) == Self.blanks(english[0]), "\(key)") }
        }
    }

    /// All values under a language, whatever its plurals look like.
    private static func texts(in part: Any) -> [String] {
        guard let part = part as? [String: Any] else { return [] }
        return part.flatMap { name, value in name == "value" ? [value as? String ?? ""] : texts(in: value) }
    }

    private static func blanks(_ text: String) -> [String] {
        text.matches(of: /%(\d\$)?(@|lld)/).map { String($0.output.2) }.sorted()
    }
}
