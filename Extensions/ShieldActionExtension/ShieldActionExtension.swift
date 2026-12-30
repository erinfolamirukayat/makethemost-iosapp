import Foundation
import ManagedSettings
import UserNotifications

/// Handles user button taps on the system Screen Time shield:
/// - Motivation Card primary button ("I'll Do This Now"): closes the blocked app immediately.
/// - Direct App Swap primary button ("Open <App>"): transitions into MakeTheMost to launch the replacement app.
/// - Secondary button ("Bypass via ..."): transitions straight into ChallengeScreen on a single tap.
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
    
    private func isScheduleActiveNow(_ schedule: MakeTheMostSchedule) -> Bool {
        guard schedule.isEnabled else { return false }
        let cal = Calendar.current
        let now = Date()
        let weekday = cal.component(.weekday, from: now)
        guard schedule.activeDaysOfWeek.contains(weekday) else { return false }
        let mins = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        if schedule.startTimeMinutes <= schedule.endTimeMinutes {
            return mins >= schedule.startTimeMinutes && mins < schedule.endTimeMinutes
        } else {
            return mins >= schedule.startTimeMinutes || mins < schedule.endTimeMinutes
        }
    }
    
    private func handleAction(
        action: ShieldAction,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        let storage = AppGroupStorage.shared
        storage.recordVerifiedInterceptionDay()
        let schedules = storage.loadSchedules()
        let activeSchedule = schedules.first(where: { isScheduleActiveNow($0) }) ?? schedules.first
        
        switch action {
        case .primaryButtonPressed:
            let hubExp = storage.pendingHubExperience ?? activeSchedule?.pickRandomHubExperience() ?? .verseOfTheDay
            storage.pendingHubExperience = hubExp
            if hubExp == .customMotivationPrompt && (activeSchedule?.hubExperiences.count ?? 1) == 1 {
                // Personal Prompt was already displayed directly on the Screen Time shield;
                // tapping "I'll Do This Now" simply closes the distracting app!
                completionHandler(.close)
            } else {
                // Route directly into MakeTheMost's rich Focus Hub experience!
                storage.pendingExtensionDestination = "intercept-card"
                dispatchTransitionNotification(
                    title: "\(hubExp.emoji) Open \(hubExp.shortTitle)",
                    body: "Tap to open \(hubExp.shortTitle) inside MakeTheMost.",
                    destination: "intercept-card"
                )
                completionHandler(.close)
            }
            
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
        content.interruptionLevel = .timeSensitive
        content.userInfo = ["dest": destination]
        
        let request = UNNotificationRequest(
            identifier: "mtm_shield_transition_\(destination)",
            content: content,
            trigger: nil // Deliver immediately
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
