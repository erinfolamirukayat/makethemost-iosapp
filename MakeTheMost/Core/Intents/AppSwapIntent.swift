import Foundation
import AppIntents
import UIKit

/// Swift AppIntent providing zero-click app swap via Apple Shortcuts Automation.
/// If the selected replacement app is not installed on the device, opens MakeTheMost's
/// fallback screen ("Make The Most of this time") displaying the missing-app notice.
public struct PerformAppSwapIntent: AppIntent {
    public static var title: LocalizedStringResource = "Perform MakeTheMost App Swap"
    public static var description = IntentDescription("Checks active focus windows and swaps to your positive replacement app or mindful prompt.")
    
    public static var openAppWhenRun: Bool = false
    
    public init() {}
    
    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let schedules = AppGroupStorage.shared.loadSchedules()
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        
        if decision.inRewardWindow {
            return .result(dialog: "15-minute temporary unlock active (\(decision.remainingRewardSeconds / 60)m remaining).")
        }
        
        if decision.shouldShield, let matched = decision.matchedSchedule {
            if matched.defaultAction == .directAppSwap {
                let picked = matched.pickRandomReplacementApp()
                if let swapUrl = URL(string: picked.scheme), UIApplication.shared.canOpenURL(swapUrl) {
                    UIApplication.shared.open(swapUrl, options: [:], completionHandler: nil)
                    return .result(dialog: "Redirecting to \(picked.label).")
                } else if let fallbackAppUrl = URL(string: "\(AppGroupConstants.appUrlScheme)://intercept-card") {
                    // Replacement app not installed -> open MakeTheMost's Missing-App Fallback Card!
                    UIApplication.shared.open(fallbackAppUrl, options: [:], completionHandler: nil)
                    return .result(dialog: "Opening MakeTheMost.")
                }
            } else if let redirectUrl = URL(string: "\(AppGroupConstants.appUrlScheme)://redirect") {
                UIApplication.shared.open(redirectUrl, options: [:], completionHandler: nil)
                return .result(dialog: "MakeTheMost mindful pause.")
            }
        }
        
        return .result(dialog: "No active focus window.")
    }
}
