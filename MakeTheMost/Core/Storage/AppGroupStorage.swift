import Foundation
import FamilyControls

/// Manages data persistence in the shared App Group UserDefaults container
/// so both the main app and Screen Time extensions have immediate synchronized access.
public final class AppGroupStorage {
    public static let shared = AppGroupStorage()
    private let defaults = AppGroupConstants.sharedDefaults
    
    private init() {}
    
    // MARK: - Onboarding & Theme
    
    public var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: "mtm_onboarding_completed") && loadUserAccount() != nil }
        set { defaults.set(newValue, forKey: "mtm_onboarding_completed") }
    }
    
    public var themeMode: String {
        get { defaults.string(forKey: "mtm_app_theme_mode") ?? "SYSTEM" }
        set { defaults.set(newValue, forKey: "mtm_app_theme_mode") }
    }
    
    // MARK: - Schedules
    
    public func loadSchedules() -> [MakeTheMostSchedule] {
        guard let data = defaults.data(forKey: AppGroupConstants.keySchedules) else {
            return []
        }
        return (try? JSONDecoder().decode([MakeTheMostSchedule].self, from: data)) ?? []
    }
    
    public func saveSchedules(_ schedules: [MakeTheMostSchedule]) {
        if let data = try? JSONEncoder().encode(schedules) {
            defaults.set(data, forKey: AppGroupConstants.keySchedules)
        }
    }
    
    /// Safely deserializes cross-platform schedules JSON so Android package-name schedules never crash iOS.
    public func decodeSchedulesFromCloudJson(_ jsonString: String?) -> [MakeTheMostSchedule]? {
        guard let jsonString = jsonString, !jsonString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let data = jsonString.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode([MakeTheMostSchedule].self, from: data)
    }
    
    // MARK: - Daily Compliance Summaries
    
    public func loadDailySummaries() -> [DailyComplianceSummary] {
        guard let data = defaults.data(forKey: "mtm_daily_summaries_json"),
              let list = try? JSONDecoder().decode([DailyComplianceSummary].self, from: data) else {
            return []
        }
        return list
    }
    
    public func saveDailySummaries(_ summaries: [DailyComplianceSummary]) {
        let trimmed = Array(summaries.suffix(90)) // 90-day auto-prune matching Android
        if let data = try? JSONEncoder().encode(trimmed) {
            defaults.set(data, forKey: "mtm_daily_summaries_json")
        }
    }
    
    public static func todayIsoString() -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .gregorian)
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }
    
    public func updateTodaySummary(_ transform: (inout DailyComplianceSummary) -> Void) -> DailyComplianceSummary {
        let today = Self.todayIsoString()
        var list = loadDailySummaries()
        if let idx = list.firstIndex(where: { $0.dateIso == today }) {
            transform(&list[idx])
            saveDailySummaries(list)
            return list[idx]
        } else {
            var fresh = DailyComplianceSummary(dateIso: today)
            transform(&fresh)
            list.append(fresh)
            saveDailySummaries(list)
            return fresh
        }
    }
    
    // MARK: - Custom Motivation Cards
    
    public func loadMotivationCards() -> [String] {
        if let saved = defaults.stringArray(forKey: "mtm_custom_motivation_cards"), !saved.isEmpty {
            return saved
        }
        return PresetCatalog.defaultMotivationCards
    }
    
    public func saveMotivationCards(_ cards: [String]) {
        defaults.set(cards, forKey: "mtm_custom_motivation_cards")
    }
    
    // MARK: - User Account & Offline Cache
    
    public func loadUserAccount() -> UserAccount? {
        guard let data = defaults.data(forKey: AppGroupConstants.keyUserAccount),
              let account = try? JSONDecoder().decode(UserAccount.self, from: data) else {
            return nil
        }
        return account
    }
    
    public func saveUserAccount(_ account: UserAccount) {
        if let data = try? JSONEncoder().encode(account) {
            defaults.set(data, forKey: AppGroupConstants.keyUserAccount)
            // Also cache by email for offline sign-in fallback
            defaults.set(data, forKey: "mtm_cached_user_\(account.email.lowercased())")
        }
    }
    
    public func loadCachedAccountForOfflineFallback(email: String) -> UserAccount? {
        let key = "mtm_cached_user_\(email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())"
        guard let data = defaults.data(forKey: key),
              let account = try? JSONDecoder().decode(UserAccount.self, from: data) else {
            return nil
        }
        return account
    }
    
    public func clearActiveUserSession() {
        defaults.removeObject(forKey: AppGroupConstants.keyUserAccount)
        defaults.set(false, forKey: "mtm_onboarding_completed")
    }
    
    public func wipeAllLocalData(email: String? = nil) {
        clearActiveUserSession()
        if let email = email, !email.isEmpty {
            defaults.removeObject(forKey: "mtm_cached_user_\(email.lowercased())")
        }
        defaults.removeObject(forKey: AppGroupConstants.keySchedules)
        defaults.removeObject(forKey: AppGroupConstants.keyActiveBypasses)
        defaults.removeObject(forKey: "mtm_daily_summaries_json")
        defaults.removeObject(forKey: "mtm_custom_motivation_cards")
    }
    
    // MARK: - Pending Shield Extension Transitions
    
    public var pendingExtensionDestination: String? {
        get { defaults.string(forKey: "mtm_pending_extension_dest") }
        set {
            if let val = newValue {
                defaults.set(val, forKey: "mtm_pending_extension_dest")
            } else {
                defaults.removeObject(forKey: "mtm_pending_extension_dest")
            }
        }
    }
    
    // MARK: - 15-Minute Reward Window / Active Bypasses
    
    public func getActiveBypasses() -> [String: ActiveBypassReward] {
        guard let data = defaults.data(forKey: AppGroupConstants.keyActiveBypasses),
              let map = try? JSONDecoder().decode([String: ActiveBypassReward].self, from: data) else {
            return [:]
        }
        return map.filter { !$0.value.isExpired }
    }
    
    public func grant15MinuteRewardWindow(targetIdentifier: String = "ALL_APPS") {
        var current = getActiveBypasses()
        let expiresAtMs = Int64(Date().addingTimeInterval(AppGroupConstants.defaultRewardWindowSeconds).timeIntervalSince1970 * 1000)
        current[targetIdentifier] = ActiveBypassReward(
            targetIdentifier: targetIdentifier,
            expiresAtTimestampMs: expiresAtMs
        )
        if let data = try? JSONEncoder().encode(current) {
            defaults.set(data, forKey: AppGroupConstants.keyActiveBypasses)
        }
    }
    
    public func isRewardWindowActive(targetIdentifier: String = "ALL_APPS") -> Bool {
        let bypasses = getActiveBypasses()
        if let global = bypasses["ALL_APPS"], !global.isExpired {
            return true
        }
        if let specific = bypasses[targetIdentifier], !specific.isExpired {
            return true
        }
        return false
    }
    
    public func remainingRewardSeconds(targetIdentifier: String = "ALL_APPS") -> Int {
        let bypasses = getActiveBypasses()
        if let global = bypasses["ALL_APPS"], !global.isExpired {
            return global.remainingSeconds
        }
        if let specific = bypasses[targetIdentifier], !specific.isExpired {
            return specific.remainingSeconds
        }
        return 0
    }
    
    // MARK: - Shared Shield Configuration
    
    public func loadShieldConfig() -> SharedShieldConfig {
        guard let data = defaults.data(forKey: "mtm_shared_shield_config"),
              let config = try? JSONDecoder().decode(SharedShieldConfig.self, from: data) else {
            return SharedShieldConfig()
        }
        return config
    }
    
    public func updateShieldConfig(_ config: SharedShieldConfig) {
        if let data = try? JSONEncoder().encode(config) {
            defaults.set(data, forKey: "mtm_shared_shield_config")
        }
    }
    
    // MARK: - Family Activity Selection Persistence
    
    public func saveFamilyActivitySelection(_ selection: FamilyActivitySelection) {
        if let data = try? JSONEncoder().encode(selection) {
            defaults.set(data, forKey: AppGroupConstants.keyFamilyActivitySelection)
        }
    }
    
    public func loadFamilyActivitySelection() -> FamilyActivitySelection? {
        guard let data = defaults.data(forKey: AppGroupConstants.keyFamilyActivitySelection),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            return nil
        }
        return selection
    }
}
