import Foundation
import ManagedSettings
import UserNotifications

/// Handles user button taps on MakeTheMost's Screen Time shield:
/// - Primary button ("Open Verse of the Day", "Open Language Spark", etc.): opens MakeTheMost directly into the Focus Hub
///   in ONE single tap via `ShieldActionResponse.openParentalControlsApp` on iOS 26.5+ (falling back to an immediate
///   Time-Sensitive notification banner on older iOS versions).
/// - Single Personal Prompt primary button ("I'll Do This Now"): closes the distracting app immediately.
/// - Secondary button ("15-Min Bypass • ..."): opens MakeTheMost directly into ChallengeScreen in ONE single tap.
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
                // Open MakeTheMost directly onto the Focus Hub in 1 tap (skipping 5s countdown)
                storage.pendingExtensionDestination = "intercept-card"
                storage.flushSynchronously()
                openHostAppDirectlyOrNotifyFallback(
                    fallbackTitle: "\(hubExp.emoji) Open \(hubExp.shortTitle)",
                    fallbackBody: "Tap to open \(hubExp.shortTitle) inside MakeTheMost.",
                    destination: "intercept-card",
                    completionHandler: completionHandler
                )
            }
            
        case .secondaryButtonPressed:
            // Open MakeTheMost directly onto the 15-Minute Bypass Challenge in 1 tap
            storage.pendingExtensionDestination = "breakout"
            storage.flushSynchronously()
            openHostAppDirectlyOrNotifyFallback(
                fallbackTitle: "15-Minute Bypass Challenge",
                fallbackBody: "Tap to start your Bypass Challenge right away.",
                destination: "breakout",
                completionHandler: completionHandler
            )
            
        @unknown default:
            completionHandler(.close)
        }
    }
    
    private func openHostAppDirectlyOrNotifyFallback(
        fallbackTitle: String,
        fallbackBody: String,
        destination: String,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        #if compiler(>=6.3)
        if #available(iOS 26.5, *) {
            completionHandler(.openParentalControlsApp)
            return
        }
        #endif
        
        dispatchTransitionNotification(
            title: fallbackTitle,
            body: fallbackBody,
            destination: destination
        )
        completionHandler(.close)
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
