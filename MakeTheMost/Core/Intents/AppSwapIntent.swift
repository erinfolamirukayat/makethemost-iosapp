import Foundation
import AppIntents
import ManagedSettings
import UserNotifications
import UIKit

public extension Notification.Name {
    static let mtmShortcutRedirectTriggered = Notification.Name("mtmShortcutRedirectTriggered")
}

/// Swift AppIntent providing zero-click interception via Apple Shortcuts Automation.
/// - Outside schedule hours (or during an active 15-minute bypass): exits silently in the background with zero UI interruption.
/// - During an active focus window: escalates directly to the foreground onto MakeTheMost's 5-second Redirection Notice -> Focus Hub.
public struct PerformAppSwapIntent: AppIntent {
    public static var title: LocalizedStringResource = "Perform MakeTheMost App Swap"
    public static var description = IntentDescription("Checks active focus windows and launches MakeTheMost's 5-second redirection into your Focus Hub.")
    
    #if compiler(>=6.2)
    @available(iOS 26.0, *)
    public static var supportedModes: IntentModes {
        [.background, .foreground(.dynamic)]
    }
    #else
    public static var openAppWhenRun: Bool = true
    #endif
    
    public init() {}
    
    @MainActor
    public func perform() async throws -> some IntentResult {
        let storage = AppGroupStorage.shared
        let schedules = storage.loadSchedules()
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        
        // Only clear duplicate Screen Time app shield when this active schedule explicitly hides it for Shortcuts
        if let matched = decision.matchedSchedule, matched.usesShortcutsAutoSwap {
            let store = ManagedSettingsStore()
            store.shield.applications = nil
            store.shield.applicationCategories = nil
        }
        
        // Do nothing silently if no schedule is active or if user is inside an earned 15-minute bypass window
        guard decision.shouldShield, !decision.inRewardWindow else {
            return .result()
        }
        
        let hubExp = decision.matchedSchedule?.pickRandomHubExperience() ?? .verseOfTheDay
        storage.pendingHubExperience = hubExp
        storage.pendingExtensionDestination = "redirect"
        
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            do {
                try await continueInForeground(alwaysConfirm: false)
                NotificationCenter.default.post(name: .mtmShortcutRedirectTriggered, object: nil)
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 180_000_000)
                    NotificationCenter.default.post(name: .mtmShortcutRedirectTriggered, object: nil)
                }
                return .result()
            } catch {
                // Fallback if silent foreground transition is restricted by current iOS context
                if systemContext.currentMode.canContinueInForeground {
                    try? await continueInForeground(alwaysConfirm: true)
                    NotificationCenter.default.post(name: .mtmShortcutRedirectTriggered, object: nil)
                    return .result()
                }
            }
        }
        #endif
        
        NotificationCenter.default.post(name: .mtmShortcutRedirectTriggered, object: nil)
        if let redirectUrl = URL(string: "\(AppGroupConstants.appUrlScheme)://redirect") {
            UIApplication.shared.open(redirectUrl, options: [:], completionHandler: nil)
        }
        Self.dispatchFallbackTransitionNotification(hubExp: hubExp)
        return .result()
    }
    
    private static func dispatchFallbackTransitionNotification(hubExp: HubExperienceType) {
        let content = UNMutableNotificationContent()
        content.title = "\(hubExp.emoji) Open \(hubExp.shortTitle)"
        content.body = "Tap to open \(hubExp.shortTitle) in your MakeTheMost Focus Hub."
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.userInfo = ["dest": "redirect"]
        
        let request = UNNotificationRequest(
            identifier: "mtm_shortcut_transition_redirect",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
