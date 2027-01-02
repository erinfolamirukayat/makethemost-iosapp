import Foundation
import Combine
import SwiftUI

public enum AppScreenDestination: Equatable {
    case onboarding(isFromDashboard: Bool)
    case dashboard
    case ruleBuilder(scheduleToEdit: MakeTheMostSchedule?)
    case interceptFlow(schedule: MakeTheMostSchedule, targetName: String, skipCountdown: Bool)
    case challenge(targetId: String, targetName: String, category: ChallengeCategory, difficulty: ChallengeDifficulty)
}

public final class AppState: ObservableObject {
    public static let signOutCoolingSeconds = AuthValidators.signOutCoolingSeconds

    @Published public var currentScreen: AppScreenDestination
    @Published public var schedules: [MakeTheMostSchedule] = []
    @Published public var dailySummaries: [DailyComplianceSummary] = []
    @Published public var userAccount: UserAccount?
    @Published public var motivationCards: [String] = []
    @Published public var themeMode: String
    @Published public var toastMessage: String? = nil
    @Published public var interceptionSessionId: UUID = UUID()
    
    public var complianceReport: MonthlyComplianceReport {
        MonthlyComplianceReport.calculate(from: dailySummaries)
    }
    
    /// End-of-Month Compliance Banner gate: ONLY show after day 30 of the cycle (hidden during month 1)
    public var isEndOfMonthEvaluationReady: Bool {
        guard let acc = userAccount else { return false }
        let startMs = acc.trialStartsAtMs > 0 ? acc.trialStartsAtMs : acc.createdAtMs
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let daysElapsed = (nowMs - startMs) / Int64(24 * 60 * 60 * 1000)
        return daysElapsed >= 30 && !dailySummaries.isEmpty
    }
    
    public init() {
        let storage = AppGroupStorage.shared
        let savedAccount = storage.loadUserAccount()
        storage.migrateShortcutsShieldOverrideIfNeeded(forEmail: savedAccount?.email)
        let onboarded = storage.hasCompletedOnboarding && savedAccount != nil
        
        self.userAccount = savedAccount
        self.schedules = savedAccount != nil ? storage.loadSchedules(forEmail: savedAccount?.email) : []
        self.dailySummaries = savedAccount != nil ? storage.loadDailySummaries() : []
        self.motivationCards = storage.loadMotivationCards()
        self.themeMode = storage.themeMode
        self.currentScreen = onboarded ? .dashboard : .onboarding(isFromDashboard: false)
        
        if let savedAccount = savedAccount {
            Task {
                _ = try? await NeonAPIClient.shared.syncUser(account: savedAccount)
            }
        }
    }
    
    /// Strictly device-local schedule resolution on sign-in: ignores any cloud `schedulesJson`.
    public static func resolveLocalSchedulesOnSignIn(
        localSchedules: [MakeTheMostSchedule],
        cloudSchedulesJson: String?
    ) -> [MakeTheMostSchedule] {
        _ = cloudSchedulesJson
        return localSchedules
    }
    
    public func loadData() {
        let storage = AppGroupStorage.shared
        self.userAccount = storage.loadUserAccount()
        if let acc = self.userAccount {
            let localOnly = Self.resolveLocalSchedulesOnSignIn(
                localSchedules: storage.loadSchedules(forEmail: acc.email),
                cloudSchedulesJson: acc.schedulesJson
            )
            self.schedules = localOnly
            ScreenTimeManager.shared.evaluateAndApplyShields()
            ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: localOnly)
        } else {
            self.schedules = []
        }
        self.dailySummaries = self.userAccount != nil ? storage.loadDailySummaries() : []
        self.motivationCards = storage.loadMotivationCards()
        self.themeMode = storage.themeMode
    }
    
    public func setThemeMode(_ mode: String) {
        self.themeMode = mode
        AppGroupStorage.shared.themeMode = mode
    }
    
    public func addCustomMotivationCard(_ card: String) {
        let trimmed = card.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !motivationCards.contains(trimmed) {
            motivationCards.append(trimmed)
            AppGroupStorage.shared.saveMotivationCards(motivationCards)
        }
    }
    
    @discardableResult
    public func saveScheduleIfUnlocked(_ schedule: MakeTheMostSchedule) -> Bool {
        if let existingIdx = schedules.firstIndex(where: { $0.id == schedule.id }) {
            let existing = schedules[existingIdx]
            if !ScheduleEvaluator.canEditScheduleSettings(schedule: existing) {
                showToast("Locked! Settings can only be changed before the time window begins.")
                return false
            }
            schedules[existingIdx] = schedule
        } else {
            schedules.insert(schedule, at: 0)
        }
        
        // Strictly device-local save (no /api/users/sync-schedules network upload in V1)
        AppGroupStorage.shared.saveSchedules(schedules, forEmail: userAccount?.email)
        ScreenTimeManager.shared.evaluateAndApplyShields()
        ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: schedules)
        
        // Record scheduled minutes in DailyComplianceSummary and sync to /api/compliance/sync
        let durationMinutes: Int
        if schedule.endTimeMinutes >= schedule.startTimeMinutes {
            durationMinutes = schedule.endTimeMinutes - schedule.startTimeMinutes
        } else {
            durationMinutes = (24 * 60 - schedule.startTimeMinutes) + schedule.endTimeMinutes
        }
        let updatedSummary = AppGroupStorage.shared.updateTodaySummary { summary in
            summary.makeTheMostScheduledMinutes += max(30, durationMinutes)
        }
        self.dailySummaries = AppGroupStorage.shared.loadDailySummaries()
        if let acc = userAccount {
            Task {
                await NeonAPIClient.shared.syncDailyCompliance(account: acc, summary: updatedSummary)
            }
        }
        return true
    }
    
    @discardableResult
    public func deleteScheduleIfUnlocked(_ scheduleId: String) -> Bool {
        guard let existing = schedules.first(where: { $0.id == scheduleId }) else { return false }
        if !ScheduleEvaluator.canEditScheduleSettings(schedule: existing) {
            showToast("Locked! Cannot delete a schedule while its time window is active.")
            return false
        }
        schedules.removeAll { $0.id == scheduleId }
        // Strictly device-local delete (no /api/users/sync-schedules upload in V1)
        AppGroupStorage.shared.saveSchedules(schedules, forEmail: userAccount?.email)
        ScreenTimeManager.shared.evaluateAndApplyShields()
        ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: schedules)
        showToast("Deleted \"\(existing.name)\"")
        return true
    }
    
    /// Enforces immutable account email: updates Full Name (combined First + Last) and preserves Partner Email.
    public func updateProfile(fullName: String, partnerEmail: String) {
        guard var acc = userAccount else { return }
        let trimmed = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        acc.fullName = trimmed
        acc.partnerEmail = partnerEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.userAccount = acc
        AppGroupStorage.shared.saveUserAccount(acc)
        showToast("Profile updated & synced to cloud!")
        Task {
            _ = try? await NeonAPIClient.shared.syncUser(account: acc)
        }
    }
    
    /// Password-free sign-out after the 5-second mindful cooling pause.
    /// Pauses active shields while keeping local schedules safely saved on this device.
    public func signOut() {
        AppGroupStorage.shared.clearActiveUserSession()
        ScreenTimeManager.shared.liftShields()
        self.userAccount = nil
        self.schedules = []
        self.dailySummaries = []
        self.currentScreen = .onboarding(isFromDashboard: false)
        showToast("Signed out successfully")
    }
    
    public func deleteAccountAndWipeData() {
        let acc = userAccount
        AppGroupStorage.shared.wipeAllLocalData(email: acc?.email)
        ScreenTimeManager.shared.liftShields()
        self.userAccount = nil
        self.schedules = []
        self.dailySummaries = []
        self.motivationCards = PresetCatalog.defaultMotivationCards
        self.currentScreen = .onboarding(isFromDashboard: false)
        showToast("Account and local data deleted.")
        
        if let acc = acc {
            Task {
                await NeonAPIClient.shared.deleteUserAccount(account: acc)
            }
        }
    }
    
    // MARK: - Deep-Link & Shield Transition Routing
    
    public func consumePendingExtensionDestinationIfNeeded() {
        guard let pending = AppGroupStorage.shared.pendingExtensionDestination else { return }
        AppGroupStorage.shared.pendingExtensionDestination = nil
        routeInterceptionDestination(pending)
    }
    
    public func handleOpenURL(_ url: URL) {
        guard url.scheme == AppGroupConstants.appUrlScheme else { return }
        AppGroupStorage.shared.pendingExtensionDestination = nil
        routeInterceptionDestination(url.host ?? "")
    }
    
    public func routeInterceptionDestination(_ destination: String) {
        guard userAccount != nil else { return }
        guard let activeSchedule = schedules.first(where: { ScheduleEvaluator.isScheduleCurrentlyActive(schedule: $0) }) else {
            ScreenTimeManager.shared.clearExpiredOrInactiveRewardWindow()
            ScreenTimeManager.shared.liftShields()
            self.currentScreen = .dashboard
            showToast("Schedule has ended — apps are already unlocked.")
            return
        }
        AppGroupStorage.shared.recordVerifiedInterceptionDay()
        let shieldTargetName = AppGroupStorage.shared.consumePendingInterceptedTargetName()?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let firstTargetName = (shieldTargetName?.isEmpty == false ? shieldTargetName : nil)
            ?? activeSchedule.targetConfigs.first.map { PresetCatalog.cleanAppLabel($0.displayName) }
            ?? "Distracting App"
        self.interceptionSessionId = UUID()
        
        switch destination {
        case "breakout":
            // Direct single-tap transition straight into ChallengeScreen!
            self.currentScreen = .challenge(
                targetId: "ALL_APPS",
                targetName: firstTargetName,
                category: activeSchedule.challengeCategory,
                difficulty: activeSchedule.challengeDifficulty
            )
            
        case "redirect", "swap":
            // 5-second Mindful Redirection Notice -> Replacement App / Motivation Card
            self.currentScreen = .interceptFlow(
                schedule: activeSchedule,
                targetName: firstTargetName,
                skipCountdown: false
            )
            
        case "intercept-card":
            // Immediate Intercept / Missing-App Fallback Card
            self.currentScreen = .interceptFlow(
                schedule: activeSchedule,
                targetName: firstTargetName,
                skipCountdown: true
            )
            
        default:
            break
        }
    }
    
    /// Unlocks target for 15 minutes (with exact 15:00 background relock) AND records 15 bypassed minutes in DailyComplianceSummary.
    /// If the focus schedule already ended while the screen was open, skips starting a 15-minute unlock timer.
    public func completeBreakoutChallenge(targetId: String = "ALL_APPS") {
        guard ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: schedules) else {
            ScreenTimeManager.shared.clearExpiredOrInactiveRewardWindow()
            ScreenTimeManager.shared.liftShields()
            self.currentScreen = .dashboard
            showToast("Schedule has ended — apps are already unlocked.")
            return
        }
        
        AppGroupStorage.shared.grant15MinuteRewardWindow(targetIdentifier: targetId)
        ScreenTimeManager.shared.activate15MinuteRewardWindow()
        
        let updatedSummary = AppGroupStorage.shared.updateTodaySummary { summary in
            summary.makeTheMostBypassedMinutes += 15
        }
        self.dailySummaries = AppGroupStorage.shared.loadDailySummaries()
        
        if let acc = userAccount {
            Task {
                await NeonAPIClient.shared.syncDailyCompliance(account: acc, summary: updatedSummary)
            }
        }
        
        self.currentScreen = .dashboard
    }
    
    public func showToast(_ message: String) {
        self.toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            if self?.toastMessage == message {
                self?.toastMessage = nil
            }
        }
    }
}
