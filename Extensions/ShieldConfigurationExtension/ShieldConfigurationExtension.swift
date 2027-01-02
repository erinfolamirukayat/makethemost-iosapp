import UIKit
import ManagedSettings
import ManagedSettingsUI

/// Customizes the fallback iOS Screen Time shield with an Opal-inspired minimalist layout:
/// - Custom `@3x` `.alwaysOriginal` circular MakeTheMost emerald brand emblem with built-in breathing margins
///   (preventing iOS from flattening or re-tinting the icon in ugly default system gray/blue)
/// - Respects the user's MakeTheMost Appearance mode (`DARK`, `LIGHT`, or `SYSTEM`)
/// - Clean, airy typography with intentional vertical spacing and non-wrapping button labels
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
    
    private func shortChallengeLabel(for category: ChallengeCategory) -> String {
        switch category {
        case .faithScripture: return "Scripture"
        case .productivityQuotes: return "Wisdom Quote"
        case .cognitiveMath: return "Mental Math"
        case .physicalSquats: return "Squats"
        }
    }
    
    private func resolveIsDarkMode(themeMode: String) -> Bool {
        switch themeMode {
        case "LIGHT":
            return false
        case "DARK":
            return true
        default:
            return UITraitCollection.current.userInterfaceStyle != .light
        }
    }
    
    /// Renders MakeTheMost's signature circular emerald bolt badge at `@3x` with transparent outer padding
    /// and `.alwaysOriginal` rendering so iOS displays our crisp brand colors & spacing instead of a raw system glyph.
    private func renderBrandEmblem(isDark: Bool) -> UIImage {
        let canvasSize = CGSize(width: 96, height: 96)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3.0
        format.opaque = false
        
        let emerald = isDark
            ? UIColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 1.0) // #10B981 Electric Emerald
            : UIColor(red: 0.020, green: 0.588, blue: 0.412, alpha: 1.0) // #059669 Emerald-600
        
        let renderer = UIGraphicsImageRenderer(size: canvasSize, format: format)
        let img = renderer.image { ctx in
            let cg = ctx.cgContext
            
            // Subtle outer ambient halo (76x76 centered in 96x96 canvas -> 10pt breathing margin around icon)
            let outerHaloRect = CGRect(x: 10, y: 10, width: 76, height: 76)
            cg.setFillColor(emerald.withAlphaComponent(isDark ? 0.10 : 0.08).cgColor)
            cg.fillEllipse(in: outerHaloRect)
            
            // Crisp inner frosted badge circle (64x64 centered)
            let circleRect = CGRect(x: 16, y: 16, width: 64, height: 64)
            let badgeFill = isDark
                ? UIColor(red: 0.098, green: 0.114, blue: 0.165, alpha: 0.96) // #191D2A Frosted Card
                : UIColor(red: 0.925, green: 0.992, blue: 0.961, alpha: 1.0)  // #ECFDF5 Soft Emerald Tint
            cg.setFillColor(badgeFill.cgColor)
            cg.fillEllipse(in: circleRect)
            
            // 1.75pt emerald ring border
            cg.setStrokeColor(emerald.withAlphaComponent(isDark ? 0.65 : 0.50).cgColor)
            cg.setLineWidth(1.75)
            cg.strokeEllipse(in: circleRect)
            
            // Centered bold bolt glyph in brand emerald
            let symbolConfig = UIImage.SymbolConfiguration(pointSize: 27, weight: .bold)
            if let bolt = UIImage(systemName: "bolt.fill", withConfiguration: symbolConfig)?
                .withTintColor(emerald, renderingMode: .alwaysOriginal) {
                let boltOrigin = CGPoint(
                    x: (canvasSize.width - bolt.size.width) / 2.0,
                    y: (canvasSize.height - bolt.size.height) / 2.0
                )
                bolt.draw(at: boltOrigin)
            }
        }
        return img.withRenderingMode(.alwaysOriginal)
    }
    
    private func buildConfiguration(targetDisplayName: String?) -> ShieldConfiguration {
        let storage = AppGroupStorage.shared
        storage.recordVerifiedInterceptionDay()
        
        let isDark = resolveIsDarkMode(themeMode: storage.themeMode)
        let schedules = storage.loadSchedules()
        let activeSchedule = schedules.first(where: { isScheduleActiveNow($0) }) ?? schedules.first
        
        let cleanTarget: String = {
            let trimmed = (targetDisplayName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "This app" : trimmed
        }()
        storage.pendingInterceptedTargetName = (cleanTarget == "This app") ? nil : cleanTarget
        
        let titleText: String
        let subtitleText: String
        let primaryButtonText: String
        let secondaryButtonText: String
        
        if let schedule = activeSchedule {
            let shortChallenge = shortChallengeLabel(for: schedule.challengeCategory)
            secondaryButtonText = "15-Min Bypass • \(shortChallenge)"
            let hubExp = schedule.pickRandomHubExperience()
            storage.pendingHubExperience = hubExp
            storage.flushSynchronously()
            
            if hubExp == .customMotivationPrompt {
                let cards = schedule.defaultMotivationCards.isEmpty
                    ? ["Pray", "Take a brisk walk"]
                    : schedule.defaultMotivationCards
                let pickedCard = cards.randomElement() ?? "Pray"
                titleText = "Make The Most of Now"
                subtitleText = "\n“\(pickedCard)”\n\n\(cleanTarget) is paused — do this restorative habit instead.\n"
                primaryButtonText = "I'll Do This Now"
            } else {
                titleText = "Pause & Reset"
                subtitleText = "\n\(cleanTarget) is paused during \(schedule.name).\nOpen \(hubExp.shortTitle) in your Focus Hub instead.\n"
                primaryButtonText = "Open \(hubExp.shortTitle)"
            }
        } else {
            let fallback = storage.loadShieldConfig()
            titleText = fallback.title
            subtitleText = "\n\(fallback.scriptureText)\n"
            primaryButtonText = fallback.swapAppButtonTitle
            secondaryButtonText = "15-Min Bypass Challenge"
        }
        
        // Chime / Opal-inspired palette matching Theme.swift (Dark & Light modes)
        let blurStyle: UIBlurEffect.Style = isDark ? .systemThickMaterialDark : .systemThickMaterialLight
        let bgColor = isDark
            ? UIColor(red: 0.035, green: 0.039, blue: 0.059, alpha: 0.92) // Deep Obsidian #090A0F
            : UIColor(red: 0.980, green: 0.984, blue: 0.992, alpha: 0.94) // Crisp Alabaster
        let titleColor = isDark
            ? UIColor.white
            : UIColor(red: 0.035, green: 0.051, blue: 0.086, alpha: 1.0)  // #090D16
        let subtitleColor = isDark
            ? UIColor(red: 0.796, green: 0.835, blue: 0.882, alpha: 1.0)  // #CBD5E1 Slate-300
            : UIColor(red: 0.278, green: 0.333, blue: 0.412, alpha: 1.0)  // #475569 Slate-600
        let primaryBg = isDark
            ? UIColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 1.0)  // #10B981 Electric Emerald
            : UIColor(red: 0.020, green: 0.588, blue: 0.412, alpha: 1.0)  // #059669 Emerald-600
        let primaryText = isDark
            ? UIColor(red: 0.012, green: 0.133, blue: 0.094, alpha: 1.0)  // #032218 Deep Emerald Ink
            : UIColor.white
        let secondaryText = isDark
            ? UIColor(red: 0.580, green: 0.639, blue: 0.722, alpha: 1.0)  // #94A3B8 Calm Muted Slate
            : UIColor(red: 0.392, green: 0.455, blue: 0.545, alpha: 1.0)  // #64748B Slate-500
        
        return ShieldConfiguration(
            backgroundBlurStyle: blurStyle,
            backgroundColor: bgColor,
            icon: renderBrandEmblem(isDark: isDark),
            title: ShieldConfiguration.Label(
                text: titleText,
                color: titleColor
            ),
            subtitle: ShieldConfiguration.Label(
                text: subtitleText,
                color: subtitleColor
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: primaryButtonText,
                color: primaryText
            ),
            primaryButtonBackgroundColor: primaryBg,
            secondaryButtonLabel: ShieldConfiguration.Label(
                text: secondaryButtonText,
                color: secondaryText
            )
        )
    }
    
    public override func configuration(shielding application: Application) -> ShieldConfiguration {
        buildConfiguration(targetDisplayName: application.localizedDisplayName)
    }
    
    public override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        buildConfiguration(targetDisplayName: application.localizedDisplayName ?? category.localizedDisplayName)
    }
    
    public override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        buildConfiguration(targetDisplayName: webDomain.domain)
    }
    
    public override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        buildConfiguration(targetDisplayName: webDomain.domain ?? category.localizedDisplayName)
    }
}
