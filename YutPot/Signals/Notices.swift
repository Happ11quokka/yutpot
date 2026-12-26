import Foundation
import Observation
import Signals
import UIKit
import UserNotifications

/// The iPhone's notifications, as far as the app uses them.
protocol NoticeCenter: AnyObject {
    /// Nil if nobody was asked yet.
    func isAllowed() async -> Bool?
    /// Shows the system's question, if it was not answered yet.
    func ask() async -> Bool
    /// Replaces the one with the same name.
    func schedule(_ name: String, title: String, body: String, at time: DateComponents, repeats: Bool)
    func cancel(_ name: String)
}

/// The news that are pushed from outside.
protocol NewsSource: AnyObject {
    /// There is something to take back, also when the last try failed.
    var isSubscribed: Bool { get }
    func subscribe(to topic: String)
    func unsubscribe()
}

/// Which notifications somebody wants, and everything that follows from it. The news are pushed
/// through Firebase; the reminders are set on this iPhone and need no network.
@Observable
final class Notices {
    typealias Kind = UsageEvent.Notice

    static let shared = Notices(center: SystemNoticeCenter(), news: FirebaseNews.shared)

    /// What the iPhone allows. Nil until the system has asked.
    private(set) var isAllowed: Bool?
    /// What was switched on. Without the permission nothing comes of it.
    private(set) var wanted: Set<UsageEvent.Notice>
    /// Minutes after midnight.
    private(set) var fortuneTime: Int
    /// The app's own question is to be shown.
    var isAsking = false
    /// A notification was tapped, and this is where it leads.
    var target: NoticeTarget?

    @ObservationIgnored private let center: any NoticeCenter
    @ObservationIgnored private let news: any NewsSource
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date

    private enum Key { static let wanted = "notices", time = "fortuneNoticeTime", asked = "askedAboutNotices", reminder = "matchReminder" }

    init(center: any NoticeCenter, news: any NewsSource, defaults: UserDefaults = .standard, now: @escaping () -> Date = { .now }) {
        self.center = center
        self.news = news
        self.defaults = defaults
        self.now = now
        wanted = Set((defaults.stringArray(forKey: Key.wanted) ?? []).compactMap(UsageEvent.Notice.init))
        fortuneTime = defaults.object(forKey: Key.time) as? Int ?? 9 * 60
    }

    func isOn(_ notice: UsageEvent.Notice) -> Bool { isAllowed == true && wanted.contains(notice) }

    /// Call when the app comes to the front: the permission may have changed, and so may the language.
    func refresh() async {
        isAllowed = await center.isAllowed()
        center.cancel(Self.name(.match))
        apply()
    }

    // MARK: Asking

    /// Call after a match was played to its end. Asks once in the life of the app.
    func offer() {
        guard isAllowed != false, wanted.isEmpty, !defaults.bool(forKey: Key.asked) else { return }
        isAsking = true
    }

    func answer(_ isYes: Bool) async {
        defaults.set(true, forKey: Key.asked)
        isAsking = false
        Usage.shared.log(.noticeAnswer(isYes: isYes))
        guard isYes else { return }
        wanted.formUnion([.news, .match])
        saveWanted()
        await askSystem()
        apply()
    }

    // MARK: Settings

    func set(_ notice: UsageEvent.Notice, isOn: Bool) async {
        if isOn { wanted.insert(notice) } else { wanted.remove(notice) }
        saveWanted()
        Usage.shared.log(.noticeChange(notice, isOn: isOn))
        // Whoever switches one on here needs no other question.
        defaults.set(true, forKey: Key.asked)
        if isOn, isAllowed == nil { await askSystem() }
        apply()
    }

    func setFortuneTime(_ minutes: Int) {
        fortuneTime = minutes
        defaults.set(minutes, forKey: Key.time)
        apply()
    }

    // MARK: Matches

    /// Call when the app is left.
    /// - Parameter match: the one that could be gone on with.
    func leave(unfinished match: UUID?) {
        guard isOn(.match), let match else { return }
        let last = defaults.data(forKey: Key.reminder).flatMap { try? JSONDecoder().decode(MatchReminder.self, from: $0) }
        guard let reminder = MatchReminder(for: match, now: now(), last: last) else { return }
        defaults.set(try? JSONEncoder().encode(reminder), forKey: Key.reminder)
        center.schedule(Self.name(.match), title: String(localized: SignalText.matchTitle), body: String(localized: SignalText.matchBody),
                        at: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date), repeats: false)
    }

    // MARK: Private

    static func name(_ notice: UsageEvent.Notice) -> String { "notice-\(notice.rawValue)" }

    private func askSystem() async {
        let isAllowed = await center.ask()
        self.isAllowed = isAllowed
        Usage.shared.log(.noticePermission(isAllowed: isAllowed))
    }

    private func saveWanted() { defaults.set(wanted.map(\.rawValue).sorted(), forKey: Key.wanted) }

    private func apply() {
        if isOn(.fortune) {
            center.schedule(Self.name(.fortune), title: String(localized: SignalText.fortune), body: String(localized: SignalText.fortuneBody),
                            at: DateComponents(hour: fortuneTime / 60, minute: fortuneTime % 60), repeats: true)
        } else {
            center.cancel(Self.name(.fortune))
        }
        if isOn(.news) { news.subscribe(to: Self.topic) } else if news.isSubscribed { news.unsubscribe() }
    }

    private static var topic: String {
        #if DEBUG
        let isTest = true
        #else
        let isTest = false
        #endif
        return NewsTopic.name(language: Bundle.main.preferredLocalizations.first ?? "en", isTest: isTest)
    }
}

/// The real one. Also hears when a notification is tapped.
final class SystemNoticeCenter: NSObject, NoticeCenter {
    private let center = UNUserNotificationCenter.current()

    func isAllowed() async -> Bool? {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: nil
        case .denied: false
        default: true
        }
    }

    func ask() async -> Bool { (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false }

    func schedule(_ name: String, title: String, body: String, at time: DateComponents, repeats: Bool) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        center.add(UNNotificationRequest(identifier: name, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: time, repeats: repeats)))
    }

    func cancel(_ name: String) { center.removePendingNotificationRequests(withIdentifiers: [name]) }
}
