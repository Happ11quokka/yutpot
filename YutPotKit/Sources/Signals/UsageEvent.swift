import YutnoriRules

/// Everything the app may tell about how it is used, for those who allowed it. What the names and
/// values mean is in `.scratch/yutpot-signals/events.md`; keep the two together.
///
/// Two things are never in here: motion readings, and what a yut fortune said. The app promises
/// that fortunes stay on the iPhone.
public enum UsageEvent: Equatable, Sendable {
    /// Places that fill the screen.
    public enum Screen: String, CaseIterable, Sendable {
        case matchSetup = "match_setup", match, howToPlay = "how_to_play", matchHistory = "match_history"
        case toolbox, fortune, fortuneResult = "fortune_result", library, book
    }
    /// Sheets that lie over a screen for a while.
    public enum Panel: String, CaseIterable, Sendable {
        case settings, throwGuide = "throw_guide", juryeongguGuide = "juryeonggu_guide", pastFortunes = "past_fortunes"
    }
    /// What a throw is for.
    public enum Place: String, CaseIterable, Sendable { case match, fortune, yut, dice, juryeonggu }
    /// What made a throw.
    public enum Means: String, CaseIterable, Sendable { case shake, airPods = "airpods", button }
    public enum MatchSource: String, CaseIterable, Sendable { case firstLaunch = "first_launch", setup, again }
    public enum Notice: String, CaseIterable, Sendable { case news, match, fortune }
    public enum Setting: String, CaseIterable, Sendable { case sound, music, haptics }

    case screen(Screen)
    case panel(Panel)

    case matchStart(MatchSettings, MatchSource)
    case matchResume(MatchSettings)
    /// - Parameters:
    ///   - throwCount, captureCount: by everybody, since the match was last opened.
    case matchEnd(MatchSettings, wonByComputer: Bool, throwCount: Int, captureCount: Int, wasResumed: Bool)
    /// Left before the end. It can be gone on with.
    case matchLeave(MatchSettings, piecesHome: Int, throwCount: Int)
    /// Given up for a new one.
    case matchGiveUp(MatchSettings, piecesHome: Int)
    case pieceMove(YutResult, pieces: Int, captured: Int, isHome: Bool)

    case thrown(Place, Means)
    case throwMissed(Place, Means)
    /// What a throw of a person came to. There is no such thing for a fortune.
    case yutResult(YutResult, isMatch: Bool)
    case diceResult(count: Int, sum: Int)
    case juryeongguResult(face: Int)

    case throwInputSelect(Means)
    /// Something kept the AirPods from being used.
    case airPodsTrouble(String)
    case airPodsReady

    /// Three throws were made. Not what they say.
    case fortuneComplete
    case fortuneShareTap

    case bookOpen(String)
    /// - Parameter furthest: the last scene that was seen, from 1.
    case bookClose(String, furthest: Int, scenes: Int, sawSources: Bool)
    case bookSourceOpen(String)

    case settingChange(Setting, isOn: Bool)
    /// The app's own question about notifications, before the system's.
    case noticeAnswer(isYes: Bool)
    case noticePermission(isAllowed: Bool)
    case noticeChange(Notice, isOn: Bool)
    case noticeOpen(Notice)
}

/// A value as GA4 knows it.
public enum UsageValue: Equatable, Sendable {
    case text(String), number(Int)

    init(_ flag: Bool) { self = .number(flag ? 1 : 0) }
}

extension UsageEvent {
    public var name: String {
        switch self {
        case .screen: "screen_view"
        case .panel: "panel_open"
        case .matchStart: "match_start"
        case .matchResume: "match_resume"
        case .matchEnd: "match_end"
        case .matchLeave: "match_leave"
        case .matchGiveUp: "match_give_up"
        case .pieceMove: "piece_move"
        case .thrown: "throw_made"
        case .throwMissed: "throw_missed"
        case .yutResult, .diceResult, .juryeongguResult: "throw_result"
        case .throwInputSelect: "throw_input_select"
        case .airPodsTrouble: "airpods_trouble"
        case .airPodsReady: "airpods_ready"
        case .fortuneComplete: "fortune_complete"
        case .fortuneShareTap: "fortune_share_tap"
        case .bookOpen: "book_open"
        case .bookClose: "book_close"
        case .bookSourceOpen: "book_source_open"
        case .settingChange: "setting_change"
        case .noticeAnswer: "notice_answer"
        case .noticePermission: "notice_permission"
        case .noticeChange: "notice_change"
        case .noticeOpen: "notice_open"
        }
    }

    public var values: [String: UsageValue] {
        switch self {
        case .screen(let screen): return ["screen_name": .text(screen.rawValue)]
        case .panel(let panel): return ["panel": .text(panel.rawValue)]
        case .matchStart(let settings, let source): return Self.values(of: settings).with(["source": .text(source.rawValue)])
        case .matchResume(let settings): return Self.values(of: settings)
        case .matchEnd(let settings, let wonByComputer, let throwCount, let captureCount, let wasResumed):
            return Self.values(of: settings).with([
                "winner": .text(wonByComputer ? "computer" : "person"), "throw_count": .number(throwCount),
                "capture_count": .number(captureCount), "was_resumed": UsageValue(wasResumed),
            ])
        case .matchLeave(let settings, let piecesHome, let throwCount):
            return Self.values(of: settings).with(["pieces_home": .number(piecesHome), "throw_count": .number(throwCount)])
        case .matchGiveUp(let settings, let piecesHome): return Self.values(of: settings).with(["pieces_home": .number(piecesHome)])
        case .pieceMove(let result, let pieces, let captured, let isHome):
            return ["result": .text(result.rawValue), "pieces": .number(pieces), "captured": .number(captured), "is_home": UsageValue(isHome)]
        case .thrown(let place, let means), .throwMissed(let place, let means):
            return ["place": .text(place.rawValue), "means": .text(means.rawValue)]
        case .yutResult(let result, let isMatch):
            return ["place": .text((isMatch ? Place.match : .yut).rawValue), "result": .text(result.rawValue)]
        case .diceResult(let count, let sum):
            return ["place": .text(Place.dice.rawValue), "result": .text(String(sum)), "dice_count": .number(count)]
        case .juryeongguResult(let face): return ["place": .text(Place.juryeonggu.rawValue), "result": .text("face_\(face)")]
        case .throwInputSelect(let means): return ["means": .text(means.rawValue)]
        case .airPodsTrouble(let reason): return ["reason": .text(reason)]
        case .airPodsReady, .fortuneComplete, .fortuneShareTap: return [:]
        case .bookOpen(let book), .bookSourceOpen(let book): return ["book": .text(book)]
        case .bookClose(let book, let furthest, let scenes, let sawSources):
            return ["book": .text(book), "furthest_scene": .number(furthest), "scene_count": .number(scenes), "saw_sources": UsageValue(sawSources)]
        case .settingChange(let setting, let isOn): return ["setting": .text(setting.rawValue), "is_on": UsageValue(isOn)]
        case .noticeAnswer(let isYes): return ["is_yes": UsageValue(isYes)]
        case .noticePermission(let isAllowed): return ["is_allowed": UsageValue(isAllowed)]
        case .noticeChange(let notice, let isOn): return ["notice": .text(notice.rawValue), "is_on": UsageValue(isOn)]
        case .noticeOpen(let notice): return ["notice": .text(notice.rawValue)]
        }
    }

    private static func values(of settings: MatchSettings) -> [String: UsageValue] {
        [
            "side_count": .number(settings.sideCount), "computer_count": .number(settings.sides.count(where: \.isComputer)),
            "piece_count": .number(settings.piecesPerSide), "back_do": UsageValue(settings.usesBackDo),
        ]
    }
}

private extension [String: UsageValue] {
    func with(_ more: Self) -> Self { merging(more) { $1 } }
}
