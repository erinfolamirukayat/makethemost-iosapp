import Foundation
import AppIntents
import UIKit

/// Swift AppIntent providing zero-click interception via Apple Shortcuts Automation.
/// Opens MakeTheMost's 5-second Redirection Notice (`makethemost://redirect`), which gives the user
/// 5 seconds to start a Bypass Challenge if urgent, and after 5 seconds automatically opens their
/// chosen replacement app (or missing-app fallback) OR displays their Motivation Card — matching Android 1:1.
public struct PerformAppSwapIntent: AppIntent {
    public static var title: LocalizedStringResource = "Perform MakeTheMost App Swap"
    public static var description = IntentDescription("Checks active focus windows and launches MakeTheMost's 5-second redirection into your replacement app or Motivation Card.")
    
    public static var openAppWhenRun: Bool = false
    
    public init() {}
    
    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let schedules = AppGroupStorage.shared.loadSchedules()
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        
        if decision.inRewardWindow {
            return .result(dialog: "15-minute temporary unlock active (\(decision.remainingRewardSeconds / 60)m remaining).")
        }
        
        if decision.shouldShield, let redirectUrl = URL(string: "\(AppGroupConstants.appUrlScheme)://redirect") {
            UIApplication.shared.open(redirectUrl, options: [:], completionHandler: nil)
            return .result(dialog: "MakeTheMost habit redirection.")
        }
        
        return .result(dialog: "No active focus window.")
    }
}
