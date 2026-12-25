import Foundation

/// Everything about the juryeonggu in words. The faces are in the same catalog: "1.meaning" is the usual
/// reading of the old text, "1.forfeit" is ours, "1.origin" says what was changed and why, and
/// "1.dispute" how else it is read. The first two exist for every face.
enum JuryeongguText {
    typealias Text = LocalizedStringResource

    static let name = Text("주령구", table: "Juryeonggu")
    static let roll = Text("주령구 굴리기", table: "Juryeonggu")
    static let learnMore = Text("열네 면 펼쳐 보기", table: "Juryeonggu")
    static let disputed = Text("해석이 갈려요", table: "Juryeonggu")
    static let oldMeaning = Text("옛 뜻", table: "Juryeonggu")
    static let done = Text("완료", table: "Juryeonggu")

    static let more = Text("이 벌칙의 옛이야기", table: "Juryeonggu")
    static let changed = Text("벌칙은 온 가족이 함께하도록 새로 지었어요.", table: "Juryeonggu")
    static let story = Text("주령구 이야기 읽기", table: "Juryeonggu")

    /// How the old text sounds: in Hangul, and in Latin letters for people who cannot read that.
    static func reading(_ face: JuryeongguModel.Face) -> String {
        Bundle.main.localizedString(forKey: face.reading, value: nil, table: "Juryeonggu")
    }
    static func meaning(_ face: JuryeongguModel.Face) -> String { text(face, "meaning")! }
    static func forfeit(_ face: JuryeongguModel.Face) -> String { text(face, "forfeit")! }
    static func origin(_ face: JuryeongguModel.Face) -> String? { text(face, "origin") }
    static func dispute(_ face: JuryeongguModel.Face) -> String? { text(face, "dispute") }

    /// Nil when the catalog has nothing under that key.
    private static func text(_ face: JuryeongguModel.Face, _ part: String) -> String? {
        let key = "\(face.face).\(part)", text = Bundle.main.localizedString(forKey: key, value: nil, table: "Juryeonggu")
        return text == key ? nil : text
    }
}
