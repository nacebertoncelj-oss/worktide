import ManagedSettings
import UserNotifications

/// Handles "Back to work" on the shield. iOS does not let a shield button open another app, so it
/// closes the locked app and posts a notification; one tap on it opens Worktide, where focus ends.
final class ShieldActionExtension: ShieldActionDelegate {
    override func handle(action: ShieldAction, for application: ApplicationToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, completionHandler: completionHandler)
    }

    private func respond(to action: ShieldAction, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        guard action == .primaryButtonPressed else {
            completionHandler(.none)
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "Worktide"
        content.body = "Tap to get back to your plan. You can end focus there."
        // A fixed id, so pressing the button again replaces the notification instead of stacking them.
        let request = UNNotificationRequest(identifier: "backToWork", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { _ in
            completionHandler(.close)
        }
    }
}
