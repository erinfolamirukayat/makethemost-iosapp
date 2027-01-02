import Foundation
import Combine
import SwiftUI

public enum AppScreenDestination: Equatable {
    case onboarding(isFromDashboard: Bool)
    case dashboard
    case profile
    case ruleBuilder(scheduleToEdit: MakeTheMostSchedule?)
    case interceptFlow(schedule: MakeTheMostSchedule, targetName: String, isUrlTarget: Bool, skipCountdown: Bool)
    case challenge(
        targetId: String,
        targetName: String,
        isUrlTarget: Bool,
        category: ChallengeCategory,
        difficulty: ChallengeDifficulty,
        initialDrivingVoiceMode: Bool
    )
}

public final class AppState: ObservableObject {
    public static let signOutCoolingSeconds = AuthValidators.signOutCoolingSeconds

    @Published public var currentScreen: AppScreenDestination
    @Published public var selectedBottomTab: DashboardBottomTab = .home
    @Published public var schedules: [MakeTheMostSchedule] = []
    @Published public var schedulePauseStates: [String: SchedulePauseState] = [:]
    @Published public var memoryScriptureSettings: MemoryScriptureSettings
    @Published public var referralStatus: ReferralStatus
    @Published public var drivingVoiceTimestamps: [Int64] = []
    @Published public var dailySummaries: [DailyComplianceSummary] = []
    @Published public var userAccount: UserAccount?
    @Published public var motivationCards: [String] = []
    @Published public var themeMode: String
    @Published public var toastMessage: String? = nil
    @Published public var interceptionSessionId: UUID = UUID()
    
    public var complianceReport: MonthlyComplianceReport {
        MonthlyComplianceReport.calculate(from: dailySummaries)
    }
    
    /// Whether the persistent 4-tab bottom navigation bar should be rendered.
    public var shouldShowPersistentBottomNavBar: Bool {
        guard userAccount != nil else { return false }
        switch currentScreen {
        case .dashboard, .profile, .ruleBuilder:
            return true
        case .onboarding(let isFromDashboard):
            return isFromDashboard
        case .interceptFlow, .challenge:
            return false
        }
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
        self.schedulePauseStates = storage.loadSchedulePauseStates()
        self.memoryScriptureSettings = storage.loadMemoryScriptureSettings(forEmail: savedAccount?.email)
        self.referralStatus = storage.loadReferralStatus(forAccount: savedAccount)
        self.drivingVoiceTimestamps = ChallengeEngine.pruneDrivingVoiceTimestamps(
            storage.loadDrivingVoiceTimestamps(),
            nowMs: Int64(Date().timeIntervalSince1970 * 1000)
        )
        self.dailySummaries = savedAccount != nil ? storage.loadDailySummaries() : []
        self.motivationCards = storage.loadMotivationCards()
        self.themeMode = storage.themeMode
        self.currentScreen = onboarded ? .dashboard : .onboarding(isFromDashboard: false)
        
        if let savedAccount = savedAccount {
            Task {
                _ = try? await NeonAPIClient.shared.syncUser(account: savedAccount)
                if let fetchedRef = await NeonAPIClient.shared.fetchReferralStatus(account: savedAccount) {
                    await MainActor.run {
                        self.referralStatus = fetchedRef
                    }
                }
            }
        }
    }
    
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
            self.schedulePauseStates = storage.loadSchedulePauseStates()
            self.memoryScriptureSettings = storage.loadMemoryScriptureSettings(forEmail: acc.email)
            self.referralStatus = storage.loadReferralStatus(forAccount: acc)
            self.drivingVoiceTimestamps = ChallengeEngine.pruneDrivingVoiceTimestamps(
                storage.loadDrivingVoiceTimestamps(),
                nowMs: Int64(Date().timeIntervalSince1970 * 1000)
            )
            ScreenTimeManager.shared.evaluateAndApplyShields()
            ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: localOnly)
            refreshReferralStatus()
        } else {
            self.schedules = []
            self.memoryScriptureSettings = MemoryScriptureSettings()
            self.referralStatus = ReferralStatus()
        }
        self.dailySummaries = self.userAccount != nil ? storage.loadDailySummaries() : []
        self.motivationCards = storage.loadMotivationCards()
        self.themeMode = storage.themeMode
    }
    
    public func promoteDuePendingScheduleChangesIfNeeded(now: Date = Date()) {
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)
        let (resolved, didChange) = ScheduleEvaluator.resolveDuePendingScheduleChanges(
            schedules: schedules,
            nowMs: nowMs
        )
        if didChange {
            self.schedules = resolved
            AppGroupStorage.shared.saveSchedules(resolved, forEmail: userAccount?.email)
            ScreenTimeManager.shared.evaluateAndApplyShields()
            ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: resolved)
        }
    }
    
    public func setThemeMode(_ mode: String) {
        self.themeMode = mode
        AppGroupStorage.shared.themeMode = mode
    }
    
    public func addCustomMotivationCard(_ card: String) {
        let trimmed = String(card.trimmingCharacters(in: .whitespacesAndNewlines).prefix(PresetCatalog.maxCustomCardLength))
        guard !trimmed.isEmpty else { return }
        if !motivationCards.contains(trimmed) {
            motivationCards.append(trimmed)
            AppGroupStorage.shared.saveMotivationCards(motivationCards)
        }
    }
    
    // MARK: - Upgrade 8: Global Custom Memory Scripture (Editable Anytime, Even During Active Schedules!)
    
    public func setMemoryScriptureSource(_ source: ScriptureChallengeSource) {
        var updated = memoryScriptureSettings
        updated.source = source
        self.memoryScriptureSettings = updated
        AppGroupStorage.shared.saveMemoryScriptureSettings(updated, forEmail: userAccount?.email)
    }
    
    public func saveActiveMemoryScripture(
        reference: String,
        text: String
    ) -> Result<CustomMemoryScripture, AuthValidationError> {
        let result = ChallengeEngine.validateAndCreateMemoryScripture(
            reference: reference,
            text: text,
            existingId: memoryScriptureSettings.activeVerse?.id
        )
        if case .success(let verse) = result {
            var updated = memoryScriptureSettings
            updated.source = .myMemoryScripture
            updated.activeVerse = verse
            self.memoryScriptureSettings = updated
            AppGroupStorage.shared.saveMemoryScriptureSettings(updated, forEmail: userAccount?.email)
            showToast("Saved Memory Verse (\(verse.reference))!")
        }
        return result
    }
    
    // MARK: - Upgrade 9: 5-Friend Referral System
    
    public func refreshReferralStatus() {
        guard let acc = userAccount else { return }
        self.referralStatus = AppGroupStorage.shared.loadReferralStatus(forAccount: acc)
        Task {
            if let remote = await NeonAPIClient.shared.fetchReferralStatus(account: acc) {
                await MainActor.run {
                    self.referralStatus = remote
                }
            }
        }
    }
    
    public func applyFriendReferralCode(_ rawCode: String) async -> Result<String, Error> {
        guard let acc = userAccount else {
            return .failure(AuthValidationError("Please sign in first."))
        }
        do {
            let (msg, updatedStatus) = try await NeonAPIClient.shared.applyReferralCode(
                account: acc,
                referralCode: rawCode
            )
            await MainActor.run {
                if let updatedStatus = updatedStatus {
                    self.referralStatus = updatedStatus
                } else {
                    self.refreshReferralStatus()
                }
            }
            return .success(msg)
        } catch {
            return .failure(error)
        }
    }
    
    // MARK: - Upgrade 5: Choice B ("Smart Strictness") Schedule Saving, Staging & Undo
    
    @discardableResult
    public func saveScheduleIfUnlocked(_ candidate: MakeTheMostSchedule) -> Bool {
        promoteDuePendingScheduleChangesIfNeeded()
        var schedule = candidate
        schedule.name = PresetCatalog.resolveUniqueScheduleName(
            proposedName: candidate.name,
            excludingId: candidate.id,
            existingSchedules: schedules
        )
        
        if let existingIdx = schedules.firstIndex(where: { $0.id == schedule.id }) {
            let existing = schedules[existingIdx]
            let isActiveNow = ScheduleEvaluator.isScheduleCurrentlyActive(schedule: existing)
            
            if isActiveNow && !ScheduleEvaluator.isScheduleEditStrictlyStricterOrEqual(
                activeOriginal: existing,
                candidate: schedule
            ) {
                // Stage relaxing edit for the exact end of the active window!
                let effectiveAtMs = ScheduleEvaluator.calculateNextWindowEndEffectiveTimestampMs(schedule: existing)
                var stagedOriginal = existing
                var cleanCandidate = schedule
                cleanCandidate.pendingNextDaySchedule = nil
                cleanCandidate.pendingDelete = false
                cleanCandidate.pendingChangeEffectiveAtMs = nil
                stagedOriginal.pendingNextDaySchedule = cleanCandidate
                stagedOriginal.pendingDelete = false
                stagedOriginal.pendingChangeEffectiveAtMs = effectiveAtMs
                schedules[existingIdx] = stagedOriginal
                
                AppGroupStorage.shared.saveSchedules(schedules, forEmail: userAccount?.email)
                ScreenTimeManager.shared.evaluateAndApplyShields()
                ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: schedules)
                showToast("Scheduled update for \(Theme.formatMinutes(existing.endTimeMinutes))!")
                return true
            } else {
                // Inactive OR strictly stricter/equal -> apply immediately and clear any pending change
                schedule.pendingNextDaySchedule = nil
                schedule.pendingDelete = false
                schedule.pendingChangeEffectiveAtMs = nil
                schedules[existingIdx] = schedule
            }
        } else {
            schedules.insert(schedule, at: 0)
        }
        
        AppGroupStorage.shared.saveSchedules(schedules, forEmail: userAccount?.email)
        ScreenTimeManager.shared.evaluateAndApplyShields()
        ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: schedules)
        
        // Record scheduled minutes in DailyComplianceSummary and sync to /api/compliance/sync
        // (which also validates pending referrals on the server!)
        let durationMinutes = ScheduleEvaluator.calculateScheduleDurationMinutes(
            startTimeMinutes: schedule.startTimeMinutes,
            endTimeMinutes: schedule.endTimeMinutes
        )
        let updatedSummary = AppGroupStorage.shared.updateTodaySummary { summary in
            summary.makeTheMostScheduledMinutes += max(30, durationMinutes)
        }
        self.dailySummaries = AppGroupStorage.shared.loadDailySummaries()
        if let acc = userAccount {
            Task {
                let ok = await NeonAPIClient.shared.syncDailyCompliance(account: acc, summary: updatedSummary)
                if ok {
                    if let updatedRef = await NeonAPIClient.shared.fetchReferralStatus(account: acc) {
                        await MainActor.run {
                            self.referralStatus = updatedRef
                        }
                    }
                }
            }
        }
        return true
    }
    
    @discardableResult
    public func deleteScheduleIfUnlocked(_ scheduleId: String) -> Bool {
        promoteDuePendingScheduleChangesIfNeeded()
        guard let existingIdx = schedules.firstIndex(where: { $0.id == scheduleId }) else { return false }
        let existing = schedules[existingIdx]
        
        if ScheduleEvaluator.isScheduleCurrentlyActive(schedule: existing) {
            // Stage deletion for the exact end of the currently running window!
            let effectiveAtMs = ScheduleEvaluator.calculateNextWindowEndEffectiveTimestampMs(schedule: existing)
            var staged = existing
            staged.pendingNextDaySchedule = nil
            staged.pendingDelete = true
            staged.pendingChangeEffectiveAtMs = effectiveAtMs
            schedules[existingIdx] = staged
            AppGroupStorage.shared.saveSchedules(schedules, forEmail: userAccount?.email)
            showToast("\"\(existing.name)\" will delete at \(Theme.formatMinutes(existing.endTimeMinutes)).")
            return true
        }
        
        schedules.remove(at: existingIdx)
        AppGroupStorage.shared.saveSchedules(schedules, forEmail: userAccount?.email)
        AppGroupStorage.shared.saveSchedulePauseState(nil, for: scheduleId)
        self.schedulePauseStates = AppGroupStorage.shared.loadSchedulePauseStates()
        ScreenTimeManager.shared.evaluateAndApplyShields()
        ScreenTimeManager.shared.registerSchedulesWithDeviceActivity(schedules: schedules)
        showToast("Deleted \"\(existing.name)\"")
        return true
    }
    
    public func undoPendingScheduleChange(_ scheduleId: String) {
        guard let idx = schedules.firstIndex(where: { $0.id == scheduleId }) else { return }
        schedules[idx].pendingNextDaySchedule = nil
        schedules[idx].pendingDelete = false
        schedules[idx].pendingChangeEffectiveAtMs = nil
        AppGroupStorage.shared.saveSchedules(schedules, forEmail: userAccount?.email)
        showToast("Cancelled scheduled change.")
    }
    
    // MARK: - Upgrade 6: Hourly 3–5 Minute Quick Pause
    
    @discardableResult
    public func quickPauseSchedule(scheduleId: String, durationMinutes: Int) -> Bool {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let existingState = schedulePauseStates[scheduleId] ?? AppGroupStorage.shared.loadSchedulePauseState(for: scheduleId)
        guard let nextState = ScheduleEvaluator.createSchedulePauseState(
            existingState: existingState,
            durationMinutes: durationMinutes,
            nowMs: nowMs
        ) else {
            showToast("Quick pause is currently on cooldown.")
            return false
        }
        schedulePauseStates[scheduleId] = nextState
        AppGroupStorage.shared.saveSchedulePauseState(nextState, for: scheduleId)
        ScreenTimeManager.shared.activateQuickPause(untilMs: nextState.pausedUntilMs)
        showToast("Paused for \(durationMinutes) minutes.")
        return true
    }
    
    public func resumeSchedulePauseEarly(scheduleId: String) {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let existingState = schedulePauseStates[scheduleId] ?? AppGroupStorage.shared.loadSchedulePauseState(for: scheduleId)
        guard let updated = ScheduleEvaluator.resumeSchedulePauseEarly(existingState: existingState, nowMs: nowMs) else {
            return
        }
        schedulePauseStates[scheduleId] = updated
        AppGroupStorage.shared.saveSchedulePauseState(updated, for: scheduleId)
        ScreenTimeManager.shared.evaluateAndApplyShields()
        showToast("Focus schedule resumed.")
    }
    
    // MARK: - Account & Session Lifecycle
    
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
    
    public func signOut() {
        AppGroupStorage.shared.clearActiveUserSession()
        ScreenTimeManager.shared.liftShields()
        self.userAccount = nil
        self.schedules = []
        self.schedulePauseStates = [:]
        self.memoryScriptureSettings = MemoryScriptureSettings()
        self.referralStatus = ReferralStatus()
        self.drivingVoiceTimestamps = []
        self.dailySummaries = []
        self.selectedBottomTab = .home
        self.currentScreen = .onboarding(isFromDashboard: false)
        showToast("Signed out successfully")
    }
    
    public func deleteAccountAndWipeData() {
        let acc = userAccount
        AppGroupStorage.shared.wipeAllLocalData(email: acc?.email)
        ScreenTimeManager.shared.liftShields()
        self.userAccount = nil
        self.schedules = []
        self.schedulePauseStates = [:]
        self.memoryScriptureSettings = MemoryScriptureSettings()
        self.referralStatus = ReferralStatus()
        self.drivingVoiceTimestamps = []
        self.dailySummaries = []
        self.motivationCards = PresetCatalog.defaultMotivationCards
        self.selectedBottomTab = .home
        self.currentScreen = .onboarding(isFromDashboard: false)
        showToast("Account and local data deleted.")
        
        if let acc = acc {
            Task {
                await NeonAPIClient.shared.deleteUserAccount(account: acc)
            }
        }
    }
    
    // MARK: - Deep-Link (`makethemost://referral?code=` + Shield Transitions)
    
    public func consumePendingExtensionDestinationIfNeeded() {
        guard let pending = AppGroupStorage.shared.pendingExtensionDestination else { return }
        AppGroupStorage.shared.pendingExtensionDestination = nil
        routeInterceptionDestination(pending)
    }
    
    public func handleOpenURL(_ url: URL) {
        let rawString = url.absoluteString
        let extractedReferral = ReferralHelper.extractReferralCodeFromReferrerOrUri(rawString)
        if url.host?.lowercased() == "referral" || !extractedReferral.isEmpty {
            if !extractedReferral.isEmpty {
                if userAccount == nil {
                    AppGroupStorage.shared.pendingSignupReferralCode = extractedReferral
                    showToast("Invite code \(extractedReferral) applied to Sign Up!")
                } else if referralStatus.canApplyReferralCode && (referralStatus.appliedReferralCode ?? "").isEmpty {
                    selectedBottomTab = .rewards
                    currentScreen = .dashboard
                    Task {
                        let res = await applyFriendReferralCode(extractedReferral)
                        await MainActor.run {
                            if case .success(let msg) = res {
                                self.showToast(msg)
                            }
                        }
                    }
                } else {
                    selectedBottomTab = .rewards
                    currentScreen = .dashboard
                }
            }
            if url.host?.lowercased() == "referral" {
                return
            }
        }
        
        guard url.scheme == AppGroupConstants.appUrlScheme else { return }
        AppGroupStorage.shared.pendingExtensionDestination = nil
        routeInterceptionDestination(url.host ?? "")
    }
    
    public func routeInterceptionDestination(_ destination: String) {
        guard userAccount != nil else { return }
        promoteDuePendingScheduleChangesIfNeeded()
        guard let activeSchedule = schedules.first(where: { ScheduleEvaluator.isScheduleCurrentlyActive(schedule: $0) }) else {
            ScreenTimeManager.shared.clearExpiredOrInactiveRewardWindow()
            ScreenTimeManager.shared.liftShields()
            self.currentScreen = .dashboard
            showToast("Schedule has ended — apps are already unlocked.")
            return
        }
        AppGroupStorage.shared.recordVerifiedInterceptionDay()
        let isUrlTarget = AppGroupStorage.shared.lastInterceptedTargetIsUrl
        let shieldTargetName = AppGroupStorage.shared.consumePendingInterceptedTargetName()?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let firstTargetName = (shieldTargetName?.isEmpty == false ? shieldTargetName : nil)
            ?? activeSchedule.targetConfigs.first.map { PresetCatalog.cleanAppLabel($0.displayName) }
            ?? "Distracting App"
        let resolvedTargetId = activeSchedule.targetConfigs.first(where: {
            PresetCatalog.cleanAppLabel($0.displayName).caseInsensitiveCompare(firstTargetName) == .orderedSame
        })?.identifier ?? firstTargetName
        
        self.interceptionSessionId = UUID()
        
        switch destination {
        case "breakout":
            self.currentScreen = .challenge(
                targetId: resolvedTargetId,
                targetName: firstTargetName,
                isUrlTarget: isUrlTarget,
                category: activeSchedule.challengeCategory,
                difficulty: activeSchedule.challengeDifficulty,
                initialDrivingVoiceMode: false
            )
            
        case "driving-voice":
            self.currentScreen = .challenge(
                targetId: resolvedTargetId,
                targetName: firstTargetName,
                isUrlTarget: isUrlTarget,
                category: activeSchedule.challengeCategory,
                difficulty: activeSchedule.challengeDifficulty,
                initialDrivingVoiceMode: true
            )
            
        case "redirect", "swap":
            self.currentScreen = .interceptFlow(
                schedule: activeSchedule,
                targetName: firstTargetName,
                isUrlTarget: isUrlTarget,
                skipCountdown: false
            )
            
        case "intercept-card":
            self.currentScreen = .interceptFlow(
                schedule: activeSchedule,
                targetName: firstTargetName,
                isUrlTarget: isUrlTarget,
                skipCountdown: true
            )
            
        default:
            break
        }
    }
    
    /// Unlocks all shielded targets for 15 minutes (standard challenge reward) + syncs 15 bypassed minutes.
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
    
    /// Upgrade 10: Records 1 driving voice check (max 2 per rolling 60m) and unshields ONLY the single
    /// intercepted messaging/email `ApplicationToken` for 2 minutes (auto-reshielding at 2:00).
    public func completeDrivingVoiceUnlock(targetName: String) {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        var pruned = ChallengeEngine.pruneDrivingVoiceTimestamps(drivingVoiceTimestamps, nowMs: nowMs)
        pruned.append(nowMs)
        self.drivingVoiceTimestamps = pruned
        AppGroupStorage.shared.saveDrivingVoiceTimestamps(pruned)
        
        ScreenTimeManager.shared.activate2MinuteDrivingSingleAppUnlock(targetName: targetName)
        
        let updatedSummary = AppGroupStorage.shared.updateTodaySummary { summary in
            summary.makeTheMostBypassedMinutes += ChallengeEngine.drivingVoiceUnlockMinutes
        }
        self.dailySummaries = AppGroupStorage.shared.loadDailySummaries()
        
        if let acc = userAccount {
            Task {
                await NeonAPIClient.shared.syncDailyCompliance(account: acc, summary: updatedSummary)
            }
        }
        
        self.currentScreen = .dashboard
        showToast("\(targetName) unlocked for 2 minutes.")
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
