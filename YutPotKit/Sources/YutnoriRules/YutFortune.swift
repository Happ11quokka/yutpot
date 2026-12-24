/// 윷점: three tosses of all four sticks, read as one of 64 old fortunes.
public struct YutFortune: Hashable, Codable, Sendable {
    public let tosses: [YutResult]

    /// Nil unless there are exactly three tosses.
    public init?(_ tosses: [YutResult]) {
        guard tosses.count == 3 else { return nil }
        self.tosses = tosses
    }

    /// The three tosses as digits, "111" to "444". Texts are filed under it.
    public var code: String { tosses.map { String($0.fortuneDigit) }.joined() }

    /// The original line, as in 京都雜志. Sources: `.scratch/yutpot/yut-fortune-sources.md`.
    public var hanja: String { Self.lines[tosses.reduce(0) { $0 * 4 + $1.fortuneDigit - 1 }] }

    private static let lines = [
        "兒見慈母", "鼠入倉中", "昏夜得燭", "蒼蠅遇春", // 111-4
        "大水逆流", "罪中立功", "飛蛾撲燈", "金鐵遇火", // 121-4
        "鶴失羽翮", "飢者得食", "龍入大海", "龜入筍中", // 131-4
        "樹木無根", "死者復生", "寒者得衣", "貧人得寶", // 141-4
        "日入雲中", "霖天見日", "弓失羽箭", "鳥無羽翰", // 211-4
        "弱馬馱重", "鶴登于天", "飢鷹得肉", "車無兩輪", // 221-4
        "嬰兒得乳", "重病得藥", "蝴蝶得花", "弓得羽箭", // 231-4
        "拜見疎賓", "河魚失水", "水上生紋", "龍得如意", // 241-4
        "大魚入水", "炎天贈扇", "鷙鷹無爪", "擲珠江中", // 311-4
        "龍頭生角", "貧而且賤", "貧士得祿", "猫兒逢鼠", // 321-4
        "魚變成龍", "牛得蒭荳", "樹花成實", "沙門還俗", // 331-4
        "行人思家", "馬無鞭策", "行人得路", "日照草露", // 341-4
        "父母得子", "有功無賞", "龍入深淵", "盲人直門", // 411-4
        "暗中見火", "人無手臂", "利見大人", "角弓無弦", // 421-4
        "耳邊生風", "穉兒得寶", "得人還失", "亂而不吉", // 431-4
        "生事茫然", "魚呑釣鉤", "飛鳥遇人", "哥哥得弟", // 441-4
    ]
}

extension YutFortune {
    private enum CodingKeys: String, CodingKey { case tosses }

    public init(from decoder: Decoder) throws {
        let tosses = try decoder.container(keyedBy: CodingKeys.self).decode([YutResult].self, forKey: .tosses)
        guard let fortune = YutFortune(tosses) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "a fortune takes three tosses"))
        }
        self = fortune
    }
}

extension YutResult {
    /// Do 1, gae 2, geol 3, yut and mo both 4. The old book knows no back-do, so it counts as a do.
    public var fortuneDigit: Int {
        switch self {
        case .backDo, .do: 1
        case .gae: 2
        case .geol: 3
        case .yut, .mo: 4
        }
    }
}
