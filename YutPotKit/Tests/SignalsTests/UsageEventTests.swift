import Testing
import YutnoriRules
@testable import Signals

struct UsageEventTests {
    private static let settings = MatchSettings()
    /// One of each.
    static let events: [UsageEvent] = [
        .matchStart(settings, .firstLaunch), .matchResume(settings),
        .matchEnd(settings, wonByComputer: true, throwCount: 30, captureCount: 2, wasResumed: false),
        .matchLeave(settings, piecesHome: 1, throwCount: 3), .matchGiveUp(settings, piecesHome: 0),
        .pieceMove(.geol, pieces: 2, captured: 1, isHome: false),
        .diceResult(count: 6, sum: 21), .juryeongguResult(face: 14),
        .airPodsTrouble("permission_denied"), .airPodsReady, .fortuneComplete, .fortuneShareTap,
        .bookOpen("stars"), .bookClose("stars", furthest: 3, scenes: 5, sawSources: false), .bookSourceOpen("stars"),
        .noticeAnswer(isYes: true), .noticePermission(isAllowed: false),
    ] + UsageEvent.Screen.allCases.map { .screen($0) } + UsageEvent.Panel.allCases.map { .panel($0) }
        + UsageEvent.Place.allCases.flatMap { place in UsageEvent.Means.allCases.flatMap { [.thrown(place, $0), .throwMissed(place, $0)] } }
        + UsageEvent.Means.allCases.map { .throwInputSelect($0) }
        + UsageEvent.Setting.allCases.map { .settingChange($0, isOn: true) }
        + UsageEvent.Notice.allCases.flatMap { [.noticeChange($0, isOn: false), .noticeOpen($0)] }
        + [YutResult.backDo, .do, .gae, .geol, .yut, .mo].map { .yutResult($0, isMatch: true) }

    /// GA4 drops what does not fit, without a word.
    @Test func everyEventFitsGA4() {
        let reserved: Set = ["app_open", "app_update", "error", "first_open", "in_app_purchase", "notification_open", "notification_receive",
                             "notification_dismiss", "notification_foreground", "os_update", "screen_view", "session_start", "user_engagement"]
        for event in Self.events {
            #expect(isName(event.name), "\(event.name)")
            // The one reserved name that apps are meant to use.
            if event.name != "screen_view" { #expect(!reserved.contains(event.name), "\(event.name)") }
            #expect(event.values.count <= 25)
            for (key, value) in event.values {
                #expect(isName(key), "\(key)")
                if case .text(let text) = value { #expect(!text.isEmpty && text.count <= 100, "\(key) of \(event.name)") }
            }
        }
    }

    private func isName(_ name: String) -> Bool {
        name.wholeMatch(of: /[a-z][a-z0-9_]{0,39}/) != nil && !["firebase_", "google_", "ga_"].contains { name.hasPrefix($0) }
    }

    /// "이 iPhone에만 저장돼요": the app says so below the past fortunes.
    @Test func aFortuneIsCountedButNotTold() {
        #expect(UsageEvent.fortuneComplete.values.isEmpty)
        #expect(UsageEvent.fortuneShareTap.values.isEmpty)
        #expect(UsageEvent.yutResult(.mo, isMatch: false).values["place"] == .text("yut"))
    }

    @Test func aMatchSaysHowItWasSetUp() {
        var settings = MatchSettings()
        settings.sideCount = 3
        settings.seat(alone: true)
        settings.piecesPerSide = 2
        settings.usesBackDo = false
        #expect(UsageEvent.matchStart(settings, .setup).values == [
            "side_count": .number(3), "computer_count": .number(2), "piece_count": .number(2), "back_do": .number(0), "source": .text("setup"),
        ])
    }
}
