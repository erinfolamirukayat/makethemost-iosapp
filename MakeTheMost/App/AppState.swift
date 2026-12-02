import Foundation
import Combine
import SwiftUI

public enum AppScreenDestination: Equatable {
    case onboarding(isFromDashboard: Bool)
    case dashboard
    case ruleBuilder(scheduleToEdit: MakeTheMostSchedule?)
    case challenge(targetId: String, targetName: String, category: ChallengeCategory, difficulty: ChallengeDifficulty)
}

public final class AppState: ObservableObject {
    @Published public var currentScreen: AppScreenDestination
    @Published public var schedules: [MakeTheMostSchedule] = []
    @Published public var userAccount: UserAccount?
    @Published public var motivationCards: [String] = []
    @Published public var themeMode: String
    @Published public var toastMessage: String? = nil
    
    private var cancellables = Set<AnyCancellable>()
    
    public init() {
        let storage = AppGroupStorage.shared
        let savedAccount = storage.loadUserAccount()
        let onboarded = storage.hasCompletedOnboarding && savedAccount != nil
        
        self.userAccount = savedAccount
        self.schedules = savedAccount != nil ? storage.loadSchedules() : []
        self.motivationCards = storage.loadMotivationCards()
        self.themeMode = storage.themeMode
        self.currentScreen = onboarded ? .dashboard : .onboarding(isFromDashboard: false)
    }
    
    public func loadData() {
        let storage = AppGroupStorage.shared
        self.userAccount = storage.loadUserAccount()
        self.schedules = self.userAccount != nil ? storage.loadSchedules() : []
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
            syncToCloud()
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
        
        AppGroupStorage.shared.saveSchedules(schedules)
        ScreenTimeManager.shared.evaluateAndApplyShields()
        ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: schedules)
        syncToCloud()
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
        AppGroupStorage.shared.saveSchedules(schedules)
        ScreenTimeManager.shared.evaluateAndApplyShields()
        ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: schedules)
        syncToCloud()
        showToast("Deleted \"\(existing.name)\"")
        return true
    }
    
    public func updateProfile(fullName: String, email: String, partnerEmail: String) {
        guard var acc = userAccount else { return }
        acc.fullName = fullName
        if !partnerEmail.isEmpty {
            acc.partnerEmail = partnerEmail
        }
        self.userAccount = acc
        AppGroupStorage.shared.saveUserAccount(acc)
        showToast("Profile updated & synced to cloud!")
        Task {
            _ = try? await NeonAPIClient.shared.syncUser(account: acc)
        }
    }
    
    public func verifyPassword(_ password: String) -> Bool {
        guard let acc = userAccount else { return true }
        if acc.passwordHash.isEmpty { return true }
        return NeonAPIClient.sha256(password).lowercased() == acc.passwordHash.lowercased()
    }
    
    public func signOut() {
        AppGroupStorage.shared.clearUserAccount()
        ScreenTimeManager.shared.liftShields()
        self.userAccount = nil
        self.schedules = []
        self.currentScreen = .onboarding(isFromDashboard: false)
        showToast("Signed out successfully")
    }
    
    public func deleteAccountAndWipeData() {
        let acc = userAccount
        AppGroupStorage.shared.wipeAllLocalData()
        ScreenTimeManager.shared.liftShields()
        self.userAccount = nil
        self.schedules = []
        self.motivationCards = PresetCatalog.defaultMotivationCards
        self.currentScreen = .onboarding(isFromDashboard: false)
        showToast("Account and local data deleted.")
        
        if let acc = acc {
            Task {
                await NeonAPIClient.shared.deleteUserByIdentity(deviceIdHash: acc.id, email: acc.email)
            }
        }
    }
    
    public func handleOpenURL(_ url: URL) {
        guard url.scheme == AppGroupConstants.appUrlScheme else { return }
        
        switch url.host {
        case "breakout":
            let activeSchedule = schedules.first { ScheduleEvaluator.isScheduleCurrentlyActive(schedule: $0) } ?? schedules.first
            let cat = activeSchedule?.challengeCategory ?? .faithScripture
            let diff = activeSchedule?.challengeDifficulty ?? .easy
            let name = activeSchedule?.name ?? "MakeTheMost Focus"
            self.currentScreen = .challenge(
                targetId: "ALL_APPS",
                targetName: name,
                category: cat,
                difficulty: diff
            )
            
        case "swap":
            let swapUrlString = schedules.first?.swapAppUrl ?? AppGroupConstants.defaultSwapAppUrl
            if let swapUrl = URL(string: swapUrlString), UIApplication.shared.canOpenURL(swapUrl) {
                UIApplication.shared.open(swapUrl)
            } else if let fallback = URL(string: AppGroupConstants.defaultSwapWebFallbackUrl) {
                UIApplication.shared.open(fallback)
            }
            
        default:
            break
        }
    }
    
    public func completeBreakoutChallenge(targetId: String = "ALL_APPS") {
        AppGroupStorage.shared.grant15MinuteRewardWindow(targetIdentifier: targetId)
        ScreenTimeManager.shared.activate15MinuteRewardWindow()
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
    
    private func syncToCloud() {
        guard let acc = userAccount else { return }
        let currentSchedules = schedules
        let currentCards = motivationCards
        Task {
            _ = try? await NeonAPIClient.shared.syncSchedules(
                account: acc,
                schedules: currentSchedules,
                motivationCards: currentCards
            )
        }
    }
}
