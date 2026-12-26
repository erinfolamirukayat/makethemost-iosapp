import Foundation
import AppIntents
import ManagedSettings
import UIKit

public extension Notification.Name {
    static let mtmShortcutRedirectTriggered = Notification.Name("mtmShortcutRedirectTriggered")
}

/// Swift AppIntent providing zero-click interception via Apple Shortcuts Automation.
/// - Automatically marks `isShortcutsAutoSwapEnabled = true` and clears any duplicate default iOS Screen Time app shield
///   so Apple's ugly system Screen Time overlay never gets in the way of MakeTheMost's clean 5-second Redirection screen.
/// - Outside schedule hours (or during an active 15-minute bypass): exits silently in the background with zero UI interruption.
/// - During an active focus window: immediately transitions MakeTheMost to the foreground onto the 5-second Redirection Notice,
///   which after 5s automatically opens the user's replacement app (or Motivation Card) with zero button clicks.
public struct PerformAppSwapIntent: AppIntent {
    public static var title: LocalizedStringResource = "Perform MakeTheMost App Swap"
    public static var description = IntentDescription("Checks active focus windows and launches MakeTheMost's 5-second redirection into your replacement app or Motivation Card.")
    
    public static var openAppWhenRun: Bool = false
    
    #if compiler(>=6.2)
    @available(iOS 26.0, *)
    public static var supportedModes: IntentModes {
        [.background, .foreground(.dynamic)]
    }
    #endif
    
    public init() {}
    
    @MainActor
    public func perform() async throws -> some IntentResult {
        let storage = AppGroupStorage.shared
        if !storage.isShortcutsAutoSwapEnabled {
            storage.isShortcutsAutoSwapEnabled = true
        }
        
        let schedules = storage.loadSchedules()
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        
        // Ensure duplicate system Screen Time app shield isn't covering Direct App Swap schedules
        if let matched = decision.matchedSchedule, matched.defaultAction == .directAppSwap {
            let store = ManagedSettingsStore()
            store.shield.applications = nil
            store.shield.applicationCategories = nil
        }
        
        // Do nothing silently if no schedule is active or if user is inside an earned 15-minute bypass window
        guard decision.shouldShield, !decision.inRewardWindow else {
            return .result()
        }
        
        storage.pendingExtensionDestination = "redirect"
        
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if systemContext.currentMode.canContinueInForeground {
                try await continueInForeground(alwaysConfirm: false)
                NotificationCenter.default.post(name: .mtmShortcutRedirectTriggered, object: nil)
                return .result()
            }
        }
        #endif
        
        if let redirectUrl = URL(string: "\(AppGroupConstants.appUrlScheme)://redirect") {
            UIApplication.shared.open(redirectUrl, options: [:], completionHandler: nil)
        }
        return .result()
    }
}
