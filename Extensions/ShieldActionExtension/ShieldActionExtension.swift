import Foundation
import ManagedSettings
import UserNotifications

/// Handles user button taps on the system Screen Time shield and dispatches an instant
/// local notification + App Group deep-link state into MakeTheMost's Redirection or Single-Tap Challenge screen.
public class ShieldActionExtension: ShieldActionDelegate {
    
    public override func handle(
        action: ShieldAction,
        for application: ApplicationToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action: action, completionHandler: completionHandler)
    }
    
    public override func handle(
        action: ShieldAction,
        for webDomain: WebDomainToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action: action, completionHandler: completionHandler)
    }
    
    public override func handle(
        action: ShieldAction,
        for category: ActivityCategoryToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action: action, completionHandler: completionHandler)
    }
    
    private func handleAction(
        action: ShieldAction,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        let storage = AppGroupStorage.shared
        storage.recordVerifiedInterceptionDay()
        let config = storage.loadShieldConfig()
        
        switch action {
        case .primaryButtonPressed:
            // Primary Button: App Swap / Mindful Redirection Notice
            storage.pendingExtensionDestination = "redirect"
            dispatchTransitionNotification(
                title: "MakeTheMost Habit Redirection",
                body: "Tap to \(config.swapAppButtonTitle.lowercased()).",
                destination: "redirect"
            )
            completionHandler(.close)
            
        case .secondaryButtonPressed:
            // Secondary Button: Direct Single-Tap 15-Minute Bypass Challenge
            storage.pendingExtensionDestination = "breakout"
            dispatchTransitionNotification(
                title: "15-Minute Bypass Challenge",
                body: "Tap to start your Bypass Challenge right away.",
                destination: "breakout"
            )
            completionHandler(.close)
            
        @unknown default:
            completionHandler(.close)
        }
    }
    
    private func dispatchTransitionNotification(title: String, body: String, destination: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = ["dest": destination]
        
        let request = UNNotificationRequest(
            identifier: "mtm_shield_transition_\(destination)",
            content: content,
            trigger: nil // Deliver immediately
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
