import CoreText
import Foundation
import Testing

/// Every text of the app exists in every language, with the same blanks to fill in.
struct TranslationTests {
    private static let app = URL(filePath: #filePath).appending(path: "../../../../YutPot").standardizedFileURL
    static let catalogs = ["Localizable", "ThrowInput", "InfoPlist", "Toolbox/Toolbox", "Toolbox/Juryeonggu", "Fortune/Fortune", "Library/Library", "Signals/Signals"]
    private static let others = ["en", "ja", "zh-Hans", "zh-Hant", "es", "es-419", "fr", "de", "vi", "id"]

    @Test(arguments: catalogs) func everythingIsTranslated(_ name: String) throws {
        let data = try Data(contentsOf: Self.app.appending(path: "\(name).xcstrings"))
        let catalog = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(catalog["strings"] as? [String: [String: Any]])
        #expect(!strings.isEmpty)
        for (key, entry) in strings where entry["shouldTranslate"] as? Bool != false {
            #expect(entry["extractionState"] as? String != "stale", "\(key) is not used any more")
            let languages = entry["localizations"] as? [String: Any] ?? [:]
            let korean = Self.texts(in: languages["ko"] ?? [])
            #expect(!korean.isEmpty && !korean.contains(""), "no Korean for \(key)")
            for language in Self.others {
                let texts = Self.texts(in: languages[language] ?? [])
                #expect(!texts.isEmpty && !texts.contains(""), "no \(language) for \(key)")
                #expect(!texts.joined().unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) }, "Korean in the \(language) for \(key)")
                // Plurals name their blanks differently; the screen tests show those.
                if texts.count == 1, korean.count == 1 { #expect(Self.blanks(korean[0]) == Self.blanks(texts[0]), "\(language) for \(key)") }
            }
        }
    }

    /// The fonts for Japanese and Chinese hold only the letters that were needed when they were cut; see `Assets/README.md`.
    @Test(arguments: [("ja", "YujiSyuku-Regular"), ("zh-Hans", "MaShanZheng-Regular"), ("zh-Hant", "LXGWWenKaiTC-Bold")])
    func theBrushHasTheLettersOfTheQuestions(_ language: String, _ font: String) throws {
        let url = Self.app.appending(path: "../Assets/Fonts/\(font).ttf").standardizedFileURL
        let descriptors = try #require(CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor])
        let letters = CTFontCopyCharacterSet(CTFontCreateWithFontDescriptor(try #require(descriptors.first), 20, nil)) as CharacterSet
        let data = try Data(contentsOf: Self.app.appending(path: "Signals/Signals.xcstrings"))
        let strings = try #require((JSONSerialization.jsonObject(with: data) as? [String: Any])?["strings"] as? [String: [String: Any]])
        for key in ["놀이를 더 좋게 만들게 도와주시겠어요?", "다음에도 불러 드릴까요?"] {
            let title = Self.texts(in: (strings[key]?["localizations"] as? [String: Any])?[language] ?? []).joined()
            #expect(!title.isEmpty)
            #expect(title.unicodeScalars.filter { !letters.contains($0) }.isEmpty, "\(title)")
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
