import Signals
import UIKit
import UserNotifications

/// What only a delegate gets to hear: the push token, and taps on notifications.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Before this returns, or a tap that starts the app is lost.
        UNUserNotificationCenter.current().delegate = self
        Usage.shared.start()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken token: Data) {
        FirebaseNews.shared.receive(token)
    }

    // Both with a completion handler. The async ones end on another thread, and there UIKit stops the app.

    /// While the app is open only the news are shown; the reminders have done their part.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done(notification.request.trigger is UNPushNotificationTrigger ? [.banner, .list, .sound] : [])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler done: @escaping () -> Void) {
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            let name = response.notification.request.identifier, screen = response.notification.request.content.userInfo["screen"] as? String
            // The system calls this on the main thread.
            MainActor.assumeIsolated { open(name, screen: screen) }
        }
        done()
    }

    private func open(_ name: String, screen: String?) {
        let notice: UsageEvent.Notice, target: NoticeTarget?
        switch name {
        case Notices.name(.match): (notice, target) = (.match, .match)
        case Notices.name(.fortune): (notice, target) = (.fortune, .fortune)
        default: (notice, target) = (.news, screen.flatMap(NoticeTarget.init))
        }
        Usage.shared.log(.noticeOpen(notice))
        Notices.shared.target = target
    }
}
