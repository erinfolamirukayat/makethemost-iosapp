import UIKit
import ManagedSettings
import ManagedSettingsUI

/// Customizes the system Screen Time shield dynamically from the active `MakeTheMostSchedule`
/// (Motivation Card prompt OR Direct App Swap redirection copy — no forced Scripture quotes),
/// plus 1-tap Bypass Challenge button.
public class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    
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
    
    private func buildConfiguration() -> ShieldConfiguration {
        let storage = AppGroupStorage.shared
        // Record real-world proven shielding today toward 3-day troubleshooting banner auto-close
        storage.recordVerifiedInterceptionDay()
        
        let schedules = storage.loadSchedules()
        let activeSchedule = schedules.first(where: { isScheduleActiveNow($0) }) ?? schedules.first
        
        let titleText: String
        let subtitleText: String
        let primaryButtonText: String
        let secondaryButtonText: String
        
        if let schedule = activeSchedule {
            secondaryButtonText = "Bypass via \(schedule.challengeCategory.displayName)"
            
            if schedule.defaultAction == .motivationCard {
                let cards = schedule.defaultMotivationCards.isEmpty
                    ? ["Pray", "Take a brisk walk"]
                    : schedule.defaultMotivationCards
                let pickedCard = cards.randomElement() ?? "Pray"
                titleText = "Make The Most of this time"
                subtitleText = "\"\(pickedCard)\"\nPause and do this restorative habit instead."
                primaryButtonText = "I'll Do This Now"
            } else {
                let pickedApp = schedule.pickRandomReplacementApp()
                titleText = "Habit Redirection"
                subtitleText = "MakeTheMost is redirecting you to \(pickedApp.label) to help you stay more productive and purposeful."
                primaryButtonText = "Open \(pickedApp.label)"
            }
        } else {
            let fallback = storage.loadShieldConfig()
            titleText = fallback.title
            subtitleText = fallback.scriptureText
            primaryButtonText = fallback.swapAppButtonTitle
            secondaryButtonText = fallback.challengeButtonTitle
        }
        
        return ShieldConfiguration(
            backgroundBlurStyle: .systemMaterialDark,
            backgroundColor: UIColor(red: 0.04, green: 0.04, blue: 0.06, alpha: 0.98), // Deep Obsidian #090A0F
            icon: UIImage(systemName: "bolt.shield.fill") ?? UIImage(systemName: "shield.lefthalf.filled"),
            title: ShieldConfiguration.Label(
                text: titleText,
                color: UIColor.white
            ),
            subtitle: ShieldConfiguration.Label(
                text: subtitleText,
                color: UIColor(red: 0.80, green: 0.84, blue: 0.88, alpha: 1.0) // Slate-200
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: primaryButtonText,
                color: UIColor(red: 0.01, green: 0.13, blue: 0.09, alpha: 1.0) // Deep dark emerald text
            ),
            primaryButtonBackgroundColor: UIColor(red: 0.06, green: 0.73, blue: 0.51, alpha: 1.0), // Emerald #10B981
            secondaryButtonLabel: ShieldConfiguration.Label(
                text: secondaryButtonText,
                color: UIColor(red: 0.96, green: 0.62, blue: 0.04, alpha: 1.0) // Amber #F59E0B
            )
        )
    }
    
    public override func configuration(shielding application: Application) -> ShieldConfiguration {
        buildConfiguration()
    }
    
    public override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        buildConfiguration()
    }
    
    public override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        buildConfiguration()
    }
    
    public override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        buildConfiguration()
    }
}
