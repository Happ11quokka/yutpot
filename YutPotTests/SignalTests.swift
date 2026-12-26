import Foundation
import Signals
import Testing
@testable import YutPot

/// What leaves the iPhone, and only when it may.
@Suite(.serialized) final class SignalTests {
    private final class FakeSink: UsageSink {
        var said: [String] = []
        func begin() { said.append("begin") }
        func end() { said.append("end") }
        func log(_ name: String, _ values: [String: UsageValue]) { said.append(name) }
        func set(_ property: String, to value: String) { said.append("\(property)=\(value)") }
    }

    private final class FakeCenter: NoticeCenter {
        var allowed: Bool?
        var saysYes = true
        var timesAsked = 0
        var scheduled: [String: DateComponents] = [:]
        func isAllowed() async -> Bool? { allowed }
        func ask() async -> Bool {
            timesAsked += 1
            allowed = saysYes
            return saysYes
        }
        func schedule(_ name: String, title: String, body: String, at time: DateComponents, repeats: Bool) { scheduled[name] = time }
        func cancel(_ name: String) { scheduled[name] = nil }
    }

    private final class FakeNews: NewsSource {
        var topic: String?
        var isSubscribed: Bool { topic != nil }
        func subscribe(to topic: String) { self.topic = topic }
        func unsubscribe() { topic = nil }
    }

    private final class Clock { var time = Date(timeIntervalSince1970: 1_800_000_000) }

    private let suite = "SignalTests-\(UUID().uuidString)"
    private let defaults: UserDefaults
    private let sink = FakeSink(), center = FakeCenter(), news = FakeNews(), clock = Clock()

    init() { defaults = UserDefaults(suiteName: suite)! }
    deinit { UserDefaults.standard.removePersistentDomain(forName: suite) }

    private func usage() -> Usage { Usage(sink: sink, defaults: defaults) }
    private func notices() -> Notices { Notices(center: center, news: news, defaults: defaults, now: { [clock] in clock.time }) }

    // MARK: Records of use

    @Test func nothingIsSentBeforeTheAnswerNorKeptForLater() {
        let usage = usage()
        usage.start()
        usage.set("throw_input", to: "shake")
        usage.log(.screen(.match))
        usage.log(.fortuneComplete)
        #expect(sink.said.isEmpty)
        usage.answer(true)
        // Where they are now, but not what they did.
        #expect(sink.said == ["begin", "throw_input=shake", "screen_view"])
    }

    @Test func noMeansNo() {
        usage().answer(false)
        let next = usage()
        next.start()
        next.log(.fortuneComplete)
        #expect(next.isAllowed == false)
        #expect(sink.said.isEmpty)
    }

    @Test func itCanBeTakenBack() {
        usage().answer(true)
        let next = usage()
        next.start()
        next.answer(false)
        next.log(.fortuneComplete)
        #expect(sink.said == ["begin", "begin", "end"])
    }

    // MARK: Notifications

    @Test func yesBringsTheNewsAndTheMatchButNotTheFortune() async {
        let notices = notices()
        await notices.refresh()
        notices.offer()
        #expect(notices.isAsking)
        #expect(center.timesAsked == 0)
        await notices.answer(true)
        #expect(center.timesAsked == 1)
        #expect(notices.isOn(.news) && notices.isOn(.match) && !notices.isOn(.fortune))
        #expect(news.topic?.hasPrefix("test_") == true)
    }

    @Test func itAsksOnlyOnce() async {
        let notices = notices()
        await notices.refresh()
        notices.offer()
        await notices.answer(false)
        #expect(center.timesAsked == 0)
        let next = self.notices()
        await next.refresh()
        next.offer()
        #expect(!next.isAsking)
    }

    @Test func nothingComesOfItWithoutThePermission() async {
        center.saysYes = false
        let notices = notices()
        await notices.refresh()
        await notices.set(.fortune, isOn: true)
        await notices.set(.news, isOn: true)
        #expect(center.timesAsked == 1)
        #expect(center.scheduled.isEmpty && news.topic == nil)
        // Allowed in the system's settings later.
        center.allowed = true
        await notices.refresh()
        #expect(center.scheduled.count == 1 && news.topic != nil)
    }

    @Test func theFortuneComesAtTheChosenTime() async {
        let notices = notices()
        await notices.set(.fortune, isOn: true)
        #expect(center.scheduled["notice-fortune"] == DateComponents(hour: 9, minute: 0))
        notices.setFortuneTime(21 * 60 + 30)
        #expect(center.scheduled["notice-fortune"] == DateComponents(hour: 21, minute: 30))
        await notices.set(.fortune, isOn: false)
        #expect(center.scheduled.isEmpty)
    }

    @Test func anUnfinishedMatchIsRemindedOfOnce() async {
        let notices = notices(), match = UUID()
        await notices.set(.match, isOn: true)
        notices.leave(unfinished: nil)
        #expect(center.scheduled.isEmpty)
        notices.leave(unfinished: match)
        #expect(center.scheduled["notice-match"]?.hour == 19)
        // Back in the app before it comes.
        await notices.refresh()
        #expect(center.scheduled.isEmpty)
        notices.leave(unfinished: match)
        #expect(center.scheduled.count == 1)
        // It came, and they looked but did not finish.
        clock.time += 3 * 86_400
        await notices.refresh()
        notices.leave(unfinished: match)
        #expect(center.scheduled.isEmpty)
        notices.leave(unfinished: UUID())
        #expect(center.scheduled.count == 1)
    }

    @Test func theNewsAreTakenBack() async {
        let notices = notices()
        await notices.set(.news, isOn: true)
        #expect(news.isSubscribed)
        await notices.set(.news, isOn: false)
        #expect(!news.isSubscribed)
    }

    /// Whatever else the build settings do, these have to reach the app.
    @Test func firebaseWaitsForPermission() {
        let info = Bundle.main.infoDictionary ?? [:]
        for key in ["FIREBASE_ANALYTICS_COLLECTION_ENABLED", "GOOGLE_ANALYTICS_IDFV_COLLECTION_ENABLED", "GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS",
                    "FirebaseMessagingAutoInitEnabled", "FirebaseAppDelegateProxyEnabled", "FirebaseAutomaticScreenReportingEnabled"] {
            #expect(info[key] as? Bool == false, "\(key)")
        }
        // Without it nobody can subscribe to the news, and only a real iPhone shows that.
        #expect(info["FirebaseMessagingInstallationIdEnabled"] as? Bool == true)
    }
}
