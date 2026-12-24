import Foundation

/// Everything about the juryeonggu in words. The faces are in the same catalog: "1.meaning" is the usual
/// reading of the old text, "1.forfeit" is ours, "1.origin" says what was changed and why, and
/// "1.dispute" how else it is read. The first two exist for every face.
enum JuryeongguText {
    typealias Text = LocalizedStringResource

    static let name = Text("주령구", table: "Juryeonggu")
    static let roll = Text("주령구 굴리기", table: "Juryeonggu")
    static let learnMore = Text("주령구와 14면 알아보기", table: "Juryeonggu")
    static let disputed = Text("해석이 갈려요", table: "Juryeonggu")
    static let oldMeaning = Text("옛 뜻", table: "Juryeonggu")
    static let forfeitLabel = Text("벌칙", table: "Juryeonggu")
    static let allFaces = Text("열네 면", table: "Juryeonggu")
    static let done = Text("완료", table: "Juryeonggu")

    static let about = [
        Text("신라 사람들이 술자리에서 굴리며 놀던 14면 나무 주사위예요. 사각형 여섯 면과 육각형 여덟 면에 벌칙이 새겨져 있어요.", table: "Juryeonggu"),
        Text("1975년 경주 월지(안압지)에서 나왔어요. 원본은 보존 처리를 하다가 불타 없어졌고, 지금은 복제품만 남아 있어요.", table: "Juryeonggu"),
    ]
    static let changed = Text("앱의 벌칙은 온 가족이 함께할 수 있게 새로 정했어요. 글자가 놓인 자리는 실물의 전개도를 따랐어요.", table: "Juryeonggu")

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
