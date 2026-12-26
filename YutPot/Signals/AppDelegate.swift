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

    /// While the app is open only the news are shown; the reminders have done their part.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        notification.request.trigger is UNPushNotificationTrigger ? [.banner, .list, .sound] : []
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier else { return }
        let request = response.notification.request
        let screen = request.content.userInfo["screen"] as? String
        await open(request.identifier, screen: screen)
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
