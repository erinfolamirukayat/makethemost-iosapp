import Foundation
import CallKit
import FamilyControls
import ManagedSettings
import UserNotifications

/// Handles user button taps on MakeTheMost's Screen Time shield:
/// - Upgrade 1 (Active Call Single-App Access): When an active CallKit / VoIP call is in progress on an `ApplicationToken`,
///   tapping primary (`"Return to Active Call"`) unshields ONLY that single `ApplicationToken` (`except: exemptTokens`)
///   while keeping all other blocked apps, categories, and websites shielded until hang-up.
/// - Upgrade 10 (Single-App Driving Voice Token Capture): Persists the exact intercepted `ApplicationToken`
///   (`saveLastInterceptedApplicationToken`) and `lastInterceptedTargetIsUrl` flag so a Driving Voice Safety Check
///   unlocks ONLY that single messaging/email app for 2 minutes.
/// - Standard Primary & Secondary buttons: Opens MakeTheMost in 1 single tap via `ShieldActionResponse.openParentalControlsApp`
///   on iOS 26.5+ (falling back to an immediate `.timeSensitive` notification on older iOS versions).
public class ShieldActionExtension: ShieldActionDelegate {
    private let managedStore = ManagedSettingsStore()
    
    public override func handle(
        action: ShieldAction,
        for application: ApplicationToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        let storage = AppGroupStorage.shared
        storage.saveLastInterceptedApplicationToken(application)
        storage.lastInterceptedTargetIsUrl = false
        
        // Upgrade 1: Single-app unlock during an active CallKit / VoIP call (never unshields other apps or websites)
        let hasActiveCall = CXCallObserver().calls.contains { !$0.hasEnded }
        if hasActiveCall {
            switch action {
            case .primaryButtonPressed:
                storage.saveActiveCallExemptApplicationToken(application)
                exemptSingleApplicationInManagedStore(application, storage: storage)
                storage.flushSynchronously()
                completionHandler(.defer)
            case .secondaryButtonPressed:
                completionHandler(.close)
            @unknown default:
                completionHandler(.close)
            }
            return
        }
        
        handleStandardAction(action: action, storage: storage, completionHandler: completionHandler)
    }
    
    public override func handle(
        action: ShieldAction,
        for webDomain: WebDomainToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        let storage = AppGroupStorage.shared
        storage.saveLastInterceptedApplicationToken(nil)
        storage.lastInterceptedTargetIsUrl = true
        handleStandardAction(action: action, storage: storage, completionHandler: completionHandler)
    }
    
    public override func handle(
        action: ShieldAction,
        for category: ActivityCategoryToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        let storage = AppGroupStorage.shared
        storage.saveLastInterceptedApplicationToken(nil)
        handleStandardAction(action: action, storage: storage, completionHandler: completionHandler)
    }
    
    private func exemptSingleApplicationInManagedStore(_ exemptToken: ApplicationToken, storage: AppGroupStorage) {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        var exemptSet: Set<ApplicationToken> = [exemptToken]
        if let drivingUnlock = storage.loadActiveDrivingSingleAppUnlock(nowMs: nowMs),
           let tokenData = drivingUnlock.tokenData,
           let drivingToken = try? JSONDecoder().decode(ApplicationToken.self, from: tokenData) {
            exemptSet.insert(drivingToken)
        }
        
        if var currentApps = managedStore.shield.applications {
            currentApps.subtract(exemptSet)
            managedStore.shield.applications = currentApps.isEmpty ? nil : currentApps
        }
        
        let pauseStates = storage.loadSchedulePauseStates()
        let activeSchedules = storage.loadSchedules().filter { sched in
            guard isScheduleActiveNow(sched) else { return false }
            return pauseStates[sched.id]?.isCurrentlyPaused(nowMs: nowMs) != true
        }
        var categoryTokens = Set<ActivityCategoryToken>()
        for sched in activeSchedules {
            if let data = sched.selectionTokenData,
               let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
                categoryTokens.formUnion(decoded.categoryTokens)
            }
        }
        if categoryTokens.isEmpty, let fallback = storage.loadFamilyActivitySelection() {
            categoryTokens = fallback.categoryTokens
        }
        if !categoryTokens.isEmpty {
            managedStore.shield.applicationCategories = .specific(categoryTokens, except: exemptSet)
        }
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
    
    private func handleStandardAction(
        action: ShieldAction,
        storage: AppGroupStorage,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        storage.recordVerifiedInterceptionDay()
        let schedules = storage.loadSchedules()
        let activeSchedule = schedules.first(where: { isScheduleActiveNow($0) }) ?? schedules.first
        
        switch action {
        case .primaryButtonPressed:
            let isMotivationMode = (activeSchedule?.defaultAction == .motivationCard) ||
                (activeSchedule?.hubExperiences == [.customMotivationPrompt])
            if isMotivationMode {
                // Motivation Card prompt was displayed directly on the shield; tapping "I'll Do This Now" closes the distracting app!
                completionHandler(.close)
            } else {
                let hubExp = storage.pendingHubExperience ?? activeSchedule?.pickRandomHubExperience() ?? .verseOfTheDay
                storage.pendingHubExperience = hubExp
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
            let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
            let canQuickPause: Bool = {
                guard let sched = activeSchedule else { return false }
                return storage.loadSchedulePauseState(for: sched.id)?.canPauseNow(nowMs: nowMs) ?? true
            }()
            // When Quick Pause (3–5m) is available, open the Redirection screen so both Pause 3m/5m and Bypass Challenge
            // are 1 tap away; when Quick Pause is on cooldown, open ChallengeScreen directly (which also has Driving Voice Check).
            let dest = canQuickPause ? "redirect" : "breakout"
            storage.pendingExtensionDestination = dest
            storage.flushSynchronously()
            openHostAppDirectlyOrNotifyFallback(
                fallbackTitle: canQuickPause ? "Quick Pause or Bypass Challenge" : "15-Minute Bypass Challenge",
                fallbackBody: canQuickPause
                    ? "Tap to take a 3–5 min pause or start your Bypass Challenge."
                    : "Tap to start your Bypass Challenge right away.",
                destination: dest,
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
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
