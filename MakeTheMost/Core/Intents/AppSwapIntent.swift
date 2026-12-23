import Foundation
import AppIntents
import UIKit

public extension Notification.Name {
    static let mtmShortcutRedirectTriggered = Notification.Name("mtmShortcutRedirectTriggered")
}

/// Swift AppIntent providing zero-click interception via Apple Shortcuts Automation.
/// - Outside schedule hours (or during an active 15-minute bypass): exits silently in the background with zero UI interruption.
/// - During an active focus window: immediately transitions MakeTheMost to the foreground onto the 5-second Redirection Notice,
///   which after 5s opens the user's replacement app (or Motivation Card) — matching Android 1:1.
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
        let schedules = AppGroupStorage.shared.loadSchedules()
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        
        // Do nothing silently if no schedule is active or if user is inside an earned 15-minute bypass window
        guard decision.shouldShield, !decision.inRewardWindow else {
            return .result()
        }
        
        AppGroupStorage.shared.pendingExtensionDestination = "redirect"
        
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
