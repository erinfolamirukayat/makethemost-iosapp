import Foundation
import FamilyControls
import ManagedSettings

/// Manages strictly on-device persistence in the shared App Group UserDefaults container
/// so both the main app and Screen Time extensions have immediate synchronized access.
public final class AppGroupStorage {
    public static let shared = AppGroupStorage()
    private let defaults: UserDefaults

    private static let keyBannerDismissed = "mtm_troubleshooting_banner_dismissed"
    private static let keyVerifiedDays = "mtm_verified_interception_days"

    public init(defaults: UserDefaults = AppGroupConstants.sharedDefaults) {
        self.defaults = defaults
    }

    // MARK: - Onboarding & Theme

    public var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: "mtm_onboarding_completed") && loadUserAccount() != nil }
        set { defaults.set(newValue, forKey: "mtm_onboarding_completed") }
    }

    public var themeMode: String {
        get { defaults.string(forKey: "mtm_app_theme_mode") ?? "SYSTEM" }
        set { defaults.set(newValue, forKey: "mtm_app_theme_mode") }
    }

    /// Legacy global flag (no longer overrides per-schedule Screen Time shielding).
    public var isShortcutsAutoSwapEnabled: Bool {
        get { defaults.bool(forKey: "mtm_shortcuts_autoswap_enabled") }
        set { defaults.set(newValue, forKey: "mtm_shortcuts_autoswap_enabled") }
    }

    /// One-time recovery migration clearing the sticky global `mtm_shortcuts_autoswap_enabled` flag
    /// and resetting `usesShortcutsAutoSwap = false` on previously saved schedules so Screen Time
    /// app shielding is restored automatically unless explicitly re-enabled per schedule.
    public func migrateShortcutsShieldOverrideIfNeeded(forEmail email: String? = nil) {
        let migrationKey = "mtm_migrated_shortcuts_shield_fix_v2"
        guard !defaults.bool(forKey: migrationKey) else { return }
        defaults.set(true, forKey: migrationKey)
        defaults.set(false, forKey: "mtm_shortcuts_autoswap_enabled")

        let existing = loadSchedules(forEmail: email)
        if existing.contains(where: { $0.usesShortcutsAutoSwap }) {
            let cleaned = existing.map { sched -> MakeTheMostSchedule in
                var copy = sched
                copy.usesShortcutsAutoSwap = false
                return copy
            }
            saveSchedules(cleaned, forEmail: email)
        }
    }

    // MARK: - Strictly Device-Local Schedules (Scoped per Account + Active Extension Mirror)

    private func scheduleKey(for email: String) -> String {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return "mtm_local_schedules_\(clean)"
    }

    /// Loads local schedules for the active user (or explicit email).
    /// Also keeps `AppGroupConstants.keySchedules` synchronized for Screen Time extensions while signed in.
    public func loadSchedules(forEmail email: String? = nil) -> [MakeTheMostSchedule] {
        let resolvedEmail = (email ?? loadUserAccount()?.email ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        if !resolvedEmail.isEmpty {
            let scopedKey = scheduleKey(for: resolvedEmail)
            if let scopedData = defaults.data(forKey: scopedKey),
               let decoded = try? JSONDecoder().decode([MakeTheMostSchedule].self, from: scopedData) {
                let (promoted, didPromote) = MakeTheMostSchedule.resolveDuePendingChanges(schedules: decoded, nowMs: nowMs)
                if didPromote {
                    saveSchedules(promoted, forEmail: resolvedEmail)
                } else if loadUserAccount()?.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == resolvedEmail {
                    defaults.set(scopedData, forKey: AppGroupConstants.keySchedules)
                }
                return promoted
            }
            // One-time migration from legacy unscoped key if present
            if let legacyData = defaults.data(forKey: AppGroupConstants.keySchedules),
               let legacyDecoded = try? JSONDecoder().decode([MakeTheMostSchedule].self, from: legacyData),
               !legacyDecoded.isEmpty {
                let (promoted, _) = MakeTheMostSchedule.resolveDuePendingChanges(schedules: legacyDecoded, nowMs: nowMs)
                saveSchedules(promoted, forEmail: resolvedEmail)
                return promoted
            }
            return []
        }

        guard let data = defaults.data(forKey: AppGroupConstants.keySchedules),
              let decoded = try? JSONDecoder().decode([MakeTheMostSchedule].self, from: data) else {
            return []
        }
        let (promoted, didPromote) = MakeTheMostSchedule.resolveDuePendingChanges(schedules: decoded, nowMs: nowMs)
        if didPromote, let newData = try? JSONEncoder().encode(promoted) {
            defaults.set(newData, forKey: AppGroupConstants.keySchedules)
        }
        return promoted
    }

    public func saveSchedules(_ schedules: [MakeTheMostSchedule], forEmail email: String? = nil) {
        guard let data = try? JSONEncoder().encode(schedules) else { return }
        let resolvedEmail = (email ?? loadUserAccount()?.email ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        if !resolvedEmail.isEmpty {
            defaults.set(data, forKey: scheduleKey(for: resolvedEmail))
        }
        defaults.set(data, forKey: AppGroupConstants.keySchedules)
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

    // MARK: - Productivity Hub Preferences & Quick Notes

    public var preferredLanguageSpark: LanguageSparkLanguage {
        get {
            let raw = defaults.string(forKey: "mtm_hub_language_spark") ?? ""
            return LanguageSparkLanguage(rawValue: raw) ?? .spanish
        }
        set {
            defaults.set(newValue.rawValue, forKey: "mtm_hub_language_spark")
        }
    }

    public var savedVerseReferences: Set<String> {
        get { Set(defaults.stringArray(forKey: "mtm_hub_saved_verses") ?? []) }
        set { defaults.set(Array(newValue).sorted(), forKey: "mtm_hub_saved_verses") }
    }

    public func toggleSavedVerseReference(_ reference: String) -> Bool {
        var current = savedVerseReferences
        if current.contains(reference) {
            current.remove(reference)
            savedVerseReferences = current
            return false
        } else {
            current.insert(reference)
            savedVerseReferences = current
            return true
        }
    }

    public func loadQuickNotes() -> [QuickHubNote] {
        guard let data = defaults.data(forKey: "mtm_hub_quick_notes_json"),
              let notes = try? JSONDecoder().decode([QuickHubNote].self, from: data) else {
            return []
        }
        return notes
    }

    public func saveQuickNote(_ text: String) -> [QuickHubNote] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return loadQuickNotes() }
        var notes = loadQuickNotes()
        notes.insert(QuickHubNote(text: trimmed), at: 0)
        let capped = Array(notes.prefix(30))
        if let data = try? JSONEncoder().encode(capped) {
            defaults.set(data, forKey: "mtm_hub_quick_notes_json")
        }
        return capped
    }

    public func deleteQuickNote(id: String) -> [QuickHubNote] {
        var notes = loadQuickNotes()
        notes.removeAll { $0.id == id }
        if let data = try? JSONEncoder().encode(notes) {
            defaults.set(data, forKey: "mtm_hub_quick_notes_json")
        }
        return notes
    }

    /// Remembers how far the user browsed via "Next" within today's calendar day for a given Hub feed key,
    /// resetting automatically to `0` each new morning so today's primary daily item greets them fresh.
    public func hubDailyOffset(for feedKey: String, todayIso: String = AppGroupStorage.todayIsoString()) -> Int {
        let savedDay = defaults.string(forKey: "mtm_hub_offset_day_\(feedKey)") ?? ""
        if savedDay != todayIso {
            return 0
        }
        return max(0, defaults.integer(forKey: "mtm_hub_offset_val_\(feedKey)"))
    }

    @discardableResult
    public func advanceHubDailyOffset(for feedKey: String, todayIso: String = AppGroupStorage.todayIsoString()) -> Int {
        let next = hubDailyOffset(for: feedKey, todayIso: todayIso) + 1
        defaults.set(todayIso, forKey: "mtm_hub_offset_day_\(feedKey)")
        defaults.set(next, forKey: "mtm_hub_offset_val_\(feedKey)")
        return next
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

    /// Signs out the active session while keeping the user's device-local schedules safely saved!
    /// Clears only the active extension schedule mirror & active bypasses so schedules pause while signed out.
    public func clearActiveUserSession() {
        if let activeEmail = loadUserAccount()?.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           !activeEmail.isEmpty,
           let activeSchedulesData = defaults.data(forKey: AppGroupConstants.keySchedules) {
            // Guarantee email-scoped local backup is up to date before pausing active extension mirror
            if defaults.data(forKey: scheduleKey(for: activeEmail)) == nil {
                defaults.set(activeSchedulesData, forKey: scheduleKey(for: activeEmail))
            }
        }
        defaults.removeObject(forKey: AppGroupConstants.keyUserAccount)
        defaults.removeObject(forKey: AppGroupConstants.keySchedules)
        defaults.removeObject(forKey: AppGroupConstants.keyActiveBypasses)
        defaults.set(false, forKey: "mtm_onboarding_completed")
    }

    public func wipeAllLocalData(email: String? = nil) {
        let cleanEmail = (email ?? loadUserAccount()?.email ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        clearActiveUserSession()
        if !cleanEmail.isEmpty {
            defaults.removeObject(forKey: "mtm_cached_user_\(cleanEmail)")
            defaults.removeObject(forKey: scheduleKey(for: cleanEmail))
        }
        defaults.removeObject(forKey: AppGroupConstants.keySchedules)
        defaults.removeObject(forKey: AppGroupConstants.keyActiveBypasses)
        defaults.removeObject(forKey: "mtm_daily_summaries_json")
        defaults.removeObject(forKey: "mtm_custom_motivation_cards")
        defaults.removeObject(forKey: "mtm_schedule_pause_states_json")
        defaults.removeObject(forKey: "mtm_driving_voice_timestamps_json")
        defaults.removeObject(forKey: "mtm_driving_single_app_unlock_json")
        defaults.removeObject(forKey: "mtm_active_call_exempt_token_data")
        if !cleanEmail.isEmpty {
            defaults.removeObject(forKey: memoryScriptureKey(for: cleanEmail))
            defaults.removeObject(forKey: referralStatusKey(for: cleanEmail))
        }
        defaults.removeObject(forKey: Self.keyBannerDismissed)
        defaults.removeObject(forKey: Self.keyVerifiedDays)
    }

    // MARK: - Troubleshooting Banner & 3-Distinct-Calendar-Days Verification

    public var isTroubleshootingBannerDismissed: Bool {
        get { defaults.bool(forKey: Self.keyBannerDismissed) }
        set { defaults.set(newValue, forKey: Self.keyBannerDismissed) }
    }

    public func dismissTroubleshootingBannerPermanently() {
        isTroubleshootingBannerDismissed = true
    }

    public var verifiedInterceptionDays: Set<String> {
        let arr = defaults.stringArray(forKey: Self.keyVerifiedDays) ?? []
        return Set(arr)
    }

    public var verifiedInterceptionDayCount: Int {
        verifiedInterceptionDays.count
    }

    /// Records a verified shielding/interception event for `todayIso` (`YYYY-MM-DD`).
    /// Once verified across 3 distinct calendar days, the Dashboard troubleshooting banner auto-retires permanently.
    public func recordVerifiedInterceptionDay(todayIso: String = AppGroupStorage.todayIsoString()) {
        let existing = verifiedInterceptionDays
        let updated = TroubleshootingHelper.addVerifiedInterceptionDay(existingDays: existing, todayIso: todayIso)
        if updated.count != existing.count {
            defaults.set(Array(updated).sorted(), forKey: Self.keyVerifiedDays)
        }
        if updated.count >= TroubleshootingHelper.autoCloseVerifiedDaysThreshold {
            isTroubleshootingBannerDismissed = true
        }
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

    /// Synchronizes the exact Focus Hub experience shown on the Screen Time shield / Shortcut trigger
    /// with the Focus Hub view that opens in MakeTheMost.
    public var pendingHubExperience: HubExperienceType? {
        get {
            guard let raw = defaults.string(forKey: "mtm_pending_hub_experience") else { return nil }
            return HubExperienceType(rawValue: raw)
        }
        set {
            if let val = newValue {
                defaults.set(val.rawValue, forKey: "mtm_pending_hub_experience")
            } else {
                defaults.removeObject(forKey: "mtm_pending_hub_experience")
            }
        }
    }

    public func consumePendingHubExperience() -> HubExperienceType? {
        let current = pendingHubExperience
        pendingHubExperience = nil
        return current
    }

    /// Stores the localized name of the app or domain just intercepted on the Screen Time shield (e.g., "Instagram").
    public var pendingInterceptedTargetName: String? {
        get { defaults.string(forKey: "mtm_pending_intercepted_target_name") }
        set {
            if let val = newValue, !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                defaults.set(val, forKey: "mtm_pending_intercepted_target_name")
            } else {
                defaults.removeObject(forKey: "mtm_pending_intercepted_target_name")
            }
        }
    }

    public func consumePendingInterceptedTargetName() -> String? {
        let current = pendingInterceptedTargetName
        pendingInterceptedTargetName = nil
        return current
    }

    /// Flushes shared App Group UserDefaults across extension -> host app process boundary immediately
    /// before `.openParentalControlsApp` wakes the host app.
    public func flushSynchronously() {
        _ = defaults.synchronize()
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

    public func clearActiveBypasses() {
        defaults.removeObject(forKey: AppGroupConstants.keyActiveBypasses)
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

    // MARK: - Hourly 3–5 Minute Quick Pause States (Upgrade 6)

    public func loadSchedulePauseStates() -> [String: SchedulePauseState] {
        guard let data = defaults.data(forKey: "mtm_schedule_pause_states_json"),
              let map = try? JSONDecoder().decode([String: SchedulePauseState].self, from: data) else {
            return [:]
        }
        return map
    }

    public func saveSchedulePauseStates(_ states: [String: SchedulePauseState]) {
        if let data = try? JSONEncoder().encode(states) {
            defaults.set(data, forKey: "mtm_schedule_pause_states_json")
        }
    }

    public func loadSchedulePauseState(for scheduleId: String) -> SchedulePauseState? {
        loadSchedulePauseStates()[scheduleId]
    }

    public func saveSchedulePauseState(_ state: SchedulePauseState?, for scheduleId: String) {
        var all = loadSchedulePauseStates()
        if let state = state {
            all[scheduleId] = state
        } else {
            all.removeValue(forKey: scheduleId)
        }
        saveSchedulePauseStates(all)
    }

    // MARK: - Global Custom Memory Scripture Persistence (Upgrade 8 — Scoped per User Email)

    private func memoryScriptureKey(for email: String) -> String {
        "mtm_memory_scripture_\(email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())"
    }

    public func loadMemoryScriptureSettings(forEmail email: String? = nil) -> MemoryScriptureSettings {
        let cleanEmail = (email ?? loadUserAccount()?.email ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let key = cleanEmail.isEmpty ? "mtm_memory_scripture_guest" : memoryScriptureKey(for: cleanEmail)
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(MemoryScriptureSettings.self, from: data) else {
            return MemoryScriptureSettings()
        }
        return decoded
    }

    public func saveMemoryScriptureSettings(_ settings: MemoryScriptureSettings, forEmail email: String? = nil) {
        let cleanEmail = (email ?? loadUserAccount()?.email ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let key = cleanEmail.isEmpty ? "mtm_memory_scripture_guest" : memoryScriptureKey(for: cleanEmail)
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: key)
        }
    }

    // MARK: - 5-Friend Referral Status & Deep-Link Signup Code (Upgrade 9)

    private func referralStatusKey(for email: String) -> String {
        "mtm_referral_status_\(email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())"
    }

    public func loadReferralStatus(forAccount account: UserAccount? = nil) -> ReferralStatus {
        let acc = account ?? loadUserAccount()
        let cleanEmail = (acc?.email ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let fallbackCode = acc.map {
            ReferralHelper.generateLocalReferralCode(fullName: $0.fullName, userId: $0.id, email: $0.email)
        } ?? ""

        guard !cleanEmail.isEmpty,
              let data = defaults.data(forKey: referralStatusKey(for: cleanEmail)),
              var decoded = try? JSONDecoder().decode(ReferralStatus.self, from: data) else {
            return ReferralStatus(referralCode: fallbackCode)
        }
        if decoded.referralCode.isEmpty && !fallbackCode.isEmpty {
            decoded.referralCode = fallbackCode
        }
        return decoded
    }

    public func saveReferralStatus(_ status: ReferralStatus, forEmail email: String? = nil) {
        let cleanEmail = (email ?? loadUserAccount()?.email ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard !cleanEmail.isEmpty else { return }
        if let data = try? JSONEncoder().encode(status) {
            defaults.set(data, forKey: referralStatusKey(for: cleanEmail))
        }
    }

    public var pendingSignupReferralCode: String? {
        get {
            let raw = defaults.string(forKey: "mtm_pending_signup_referral_code")
            let clean = ReferralHelper.normalizeReferralCode(raw)
            return clean.isEmpty ? nil : clean
        }
        set {
            let clean = ReferralHelper.normalizeReferralCode(newValue)
            if !clean.isEmpty {
                defaults.set(clean, forKey: "mtm_pending_signup_referral_code")
            } else {
                defaults.removeObject(forKey: "mtm_pending_signup_referral_code")
            }
        }
    }

    // MARK: - Single-App Token Storage for Active Calls (Upgrade 1) & 2-Min Driving Unlock (Upgrade 10)

    public func saveActiveCallExemptApplicationToken(_ token: ApplicationToken) {
        if let data = try? JSONEncoder().encode(token) {
            defaults.set(data, forKey: "mtm_active_call_exempt_token_data")
        }
    }

    public func loadActiveCallExemptApplicationToken() -> ApplicationToken? {
        guard let data = defaults.data(forKey: "mtm_active_call_exempt_token_data") else { return nil }
        return try? JSONDecoder().decode(ApplicationToken.self, from: data)
    }

    public func clearActiveCallExemptApplicationToken() {
        defaults.removeObject(forKey: "mtm_active_call_exempt_token_data")
    }

    public func saveLastInterceptedApplicationToken(_ token: ApplicationToken?) {
        if let token = token, let data = try? JSONEncoder().encode(token) {
            defaults.set(data, forKey: "mtm_last_intercepted_app_token_data")
        } else {
            defaults.removeObject(forKey: "mtm_last_intercepted_app_token_data")
        }
    }

    public func loadLastInterceptedApplicationToken() -> ApplicationToken? {
        guard let data = defaults.data(forKey: "mtm_last_intercepted_app_token_data") else { return nil }
        return try? JSONDecoder().decode(ApplicationToken.self, from: data)
    }

    public var lastInterceptedTargetIsUrl: Bool {
        get { defaults.bool(forKey: "mtm_last_intercepted_is_url") }
        set { defaults.set(newValue, forKey: "mtm_last_intercepted_is_url") }
    }

    public struct DrivingSingleAppUnlock: Codable, Equatable {
        public let tokenData: Data?
        public let targetName: String
        public let expiresAtMs: Int64

        public init(tokenData: Data?, targetName: String, expiresAtMs: Int64) {
            self.tokenData = tokenData
            self.targetName = targetName
            self.expiresAtMs = expiresAtMs
        }

        public func isActive(nowMs: Int64) -> Bool {
            expiresAtMs > nowMs
        }
    }

    public func saveDrivingSingleAppUnlock(_ unlock: DrivingSingleAppUnlock?) {
        if let unlock = unlock, let data = try? JSONEncoder().encode(unlock) {
            defaults.set(data, forKey: "mtm_driving_single_app_unlock_json")
        } else {
            defaults.removeObject(forKey: "mtm_driving_single_app_unlock_json")
        }
    }

    public func loadActiveDrivingSingleAppUnlock(nowMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) -> DrivingSingleAppUnlock? {
        guard let data = defaults.data(forKey: "mtm_driving_single_app_unlock_json"),
              let decoded = try? JSONDecoder().decode(DrivingSingleAppUnlock.self, from: data) else {
            return nil
        }
        guard decoded.isActive(nowMs: nowMs) else {
            defaults.removeObject(forKey: "mtm_driving_single_app_unlock_json")
            return nil
        }
        return decoded
    }

    public func loadDrivingVoiceTimestamps() -> [Int64] {
        guard let data = defaults.data(forKey: "mtm_driving_voice_timestamps_json"),
              let arr = try? JSONDecoder().decode([Int64].self, from: data) else {
            return []
        }
        return arr
    }

    public func saveDrivingVoiceTimestamps(_ timestamps: [Int64]) {
        if let data = try? JSONEncoder().encode(timestamps) {
            defaults.set(data, forKey: "mtm_driving_voice_timestamps_json")
        }
    }
}
