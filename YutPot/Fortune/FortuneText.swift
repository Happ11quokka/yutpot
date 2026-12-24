import Foundation
import SwiftUI
import YutnoriRules

/// Everything the fortune screens say. The 64 fortunes are in the same catalog, under "111.line"
/// (the old line in plain Korean) and "111.reading" (ours, not from the old book).
enum FortuneText {
    typealias Text = LocalizedStringResource

    static let title = Text("윷점", table: "Fortune")
    static let forFun = Text("재미로 보는 운세", table: "Fortune")
    /// The name under the icon, so that it is written in one place only, `InfoPlist.xcstrings`.
    static let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? ""

    static let throwThreeTimes = Text("세 번 던지세요", table: "Fortune")
    static let backDoIsDo = Text("빽도는 도로 세요", table: "Fortune")
    static let opening = Text("점괘를 펼치고 있어요", table: "Fortune")
    static let order = [Text("첫 번째", table: "Fortune"), Text("두 번째", table: "Fortune"), Text("세 번째", table: "Fortune")]
    static let notYet = Text("아직", table: "Fortune")

    static let share = Text("공유하기", table: "Fortune")
    static let again = Text("다시 던지기", table: "Fortune")
    static let close = Text("닫기", table: "Fortune")
    static let done = Text("완료", table: "Fortune")
    static let cancel = Text("취소", table: "Fortune")

    static let past = Text("지난 윷점", table: "Fortune")
    static let onlyHere = Text("이 iPhone에만 저장돼요.", table: "Fortune")
    static let nothingYet = Text("지난 윷점이 없어요", table: "Fortune")
    static let howToFill = Text("윷을 세 번 던지면 여기에 남아요. 이 iPhone에만 저장돼요.", table: "Fortune")
    static let unreadable = Text("지난 윷점 일부를 읽지 못했어요. 새 윷점은 그대로 남아요.", table: "Fortune")
    static let deleteAll = Text("모두 지우기", table: "Fortune")
    static let askDeleteAll = Text("지난 윷점을 모두 지울까요?", table: "Fortune")
    static let cannotUndo = Text("지우면 되돌릴 수 없어요.", table: "Fortune")

    static func line(_ fortune: YutFortune) -> String { text(fortune, "line") }
    static func reading(_ fortune: YutFortune) -> String { text(fortune, "reading") }

    private static func text(_ fortune: YutFortune, _ part: String) -> String {
        String(localized: String.LocalizationValue("\(fortune.code).\(part)" as String), table: "Fortune")
    }

    /// "도 · 개 · 걸"
    static func tosses(_ fortune: YutFortune) -> SwiftUI.Text {
        let names = fortune.tosses.map { SwiftUI.Text($0.fortuneName) }
        return names[0] + SwiftUI.Text(verbatim: " · ") + names[1] + SwiftUI.Text(verbatim: " · ") + names[2]
    }
}

extension YutResult {
    /// A back-do counts as a do here.
    var fortuneName: LocalizedStringResource { self == .backDo ? YutResult.do.name : name }
}
