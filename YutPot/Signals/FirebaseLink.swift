import FirebaseAnalytics
import FirebaseCore
import FirebaseMessaging
import OSLog
import Signals
import UIKit

private nonisolated let log = Logger(subsystem: "com.donghyun.yutpot", category: "Signals")

/// Everything that knows Firebase is in this file. Firebase only starts once somebody allowed the
/// records of use or asked for the news.
private enum FirebaseLink {
    /// False without `GoogleService-Info.plist`, which is not in the repository. The app works without it.
    static let isReady: Bool = {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"), let options = FirebaseOptions(contentsOfFile: path) else {
            log.notice("no GoogleService-Info.plist, so nothing is sent")
            return false
        }
        FirebaseApp.configure(options: options)
        return true
    }()
}

final class FirebaseUsage: UsageSink {
    /// Our own tests are not people playing. A debug build only sends what DebugView shows, which GA4 keeps out of the reports.
    private static let isSending: Bool = {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-FIRDebugEnabled") else { return false }
        #endif
        return FirebaseLink.isReady
    }()

    func begin() {
        guard Self.isSending else { return }
        // Only for the analysis. There are no ads.
        Analytics.setConsent([.analyticsStorage: .granted, .adStorage: .denied, .adUserData: .denied, .adPersonalization: .denied])
        Analytics.setAnalyticsCollectionEnabled(true)
    }

    func end() {
        guard Self.isSending else { return }
        Analytics.setAnalyticsCollectionEnabled(false)
        Analytics.setConsent([.analyticsStorage: .denied])
        Analytics.resetAnalyticsData()
    }

    func log(_ name: String, _ values: [String: UsageValue]) {
        #if DEBUG
        YutPot.log.debug("\(name, privacy: .public) \(values.map { "\($0)=\($1)" }.sorted().joined(separator: " "), privacy: .public)")
        #endif
        guard Self.isSending else { return }
        Analytics.logEvent(name, parameters: values.mapValues { value -> Any in
            switch value {
            case .text(let text): text
            case .number(let number): number
            }
        })
    }

    func set(_ property: String, to value: String) {
        if Self.isSending { Analytics.setUserProperty(value, forName: property) }
    }
}

/// The news, as a subscription to one FCM topic.
final class FirebaseNews: NSObject, NewsSource {
    static let shared = FirebaseNews()

    /// What to subscribe to as soon as Apple and Firebase know this iPhone.
    private var wanted: String?
    /// Kept until it is really taken back, so that the next start can try again.
    private var subscribed: String? {
        get { UserDefaults.standard.string(forKey: "newsTopic") }
        set { UserDefaults.standard.set(newValue, forKey: "newsTopic") }
    }
    var isSubscribed: Bool { subscribed != nil }

    func subscribe(to topic: String) {
        guard FirebaseLink.isReady, wanted != topic else { return }
        wanted = topic
        // The token comes to `receive`, now and whenever it changes.
        UIApplication.shared.registerForRemoteNotifications()
    }

    func unsubscribe() {
        wanted = nil
        guard FirebaseLink.isReady, let topic = subscribed else { return }
        Task {
            do {
                try await Messaging.messaging().unsubscribe(fromTopic: topic)
                // Switched on again meanwhile.
                guard wanted == nil else { return }
                try await Messaging.messaging().unregister()
                UIApplication.shared.unregisterForRemoteNotifications()
                subscribed = nil
            } catch {
                log.error("could not leave \(topic, privacy: .public): \(error, privacy: .public)")
            }
        }
    }

    func receive(_ token: Data) {
        guard FirebaseLink.isReady, let topic = wanted else { return }
        Messaging.messaging().apnsToken = token
        Task {
            do {
                try await Messaging.messaging().register()
                // The language of the iPhone was changed.
                if let old = subscribed, old != topic { try await Messaging.messaging().unsubscribe(fromTopic: old) }
                guard wanted == topic else { return }
                // Kept first: rather one too many to take back than one that is forgotten.
                subscribed = topic
                try await Messaging.messaging().subscribe(toTopic: topic)
                log.info("subscribed to \(topic, privacy: .public)")
            } catch {
                log.error("could not subscribe to \(topic, privacy: .public): \(error, privacy: .public)")
            }
        }
    }
}
