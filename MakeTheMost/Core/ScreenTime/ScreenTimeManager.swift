import Foundation
import Combine
import CallKit
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Pure policy evaluator for VoIP / CallKit active-call compatibility (Upgrade 1):
/// - System `CallKit` (`InCallService`) incoming/active call controls (Answer, Hang Up, Speakerphone, Bluetooth)
///   already run outside app shields at the iOS system level.
/// - Active cellular, VoIP, or Google Meet calls NEVER globally unshield all blocked apps or websites.
/// - Instead, `shouldShieldApplications` and `shouldShieldWebDomains` remain `true` throughout active schedules,
///   and at most the single `ApplicationToken` explicitly opened via `"Return to Active Call"` is exempted in
///   `ManagedSettingsStore` (`except: exemptAppTokens`) and automatically re-locked the instant the call ends.
public struct VoipCallShieldDisposition: Equatable {
    public let shouldShieldApplications: Bool
    public let shouldShieldWebDomains: Bool

    public init(shouldShieldApplications: Bool, shouldShieldWebDomains: Bool) {
        self.shouldShieldApplications = shouldShieldApplications
        self.shouldShieldWebDomains = shouldShieldWebDomains
    }
}

public enum VoipCallShieldPolicy {
    public static func evaluate(
        scheduleRequiresShield: Bool,
        isInRewardWindow: Bool,
        hasActiveVoipOrCellularCall: Bool
    ) -> VoipCallShieldDisposition {
        _ = hasActiveVoipOrCellularCall
        guard scheduleRequiresShield, !isInRewardWindow else {
            return VoipCallShieldDisposition(
                shouldShieldApplications: false,
                shouldShieldWebDomains: false
            )
        }

        // Never globally unshield all blocked apps during a call; single-app token exemption is scoped per token.
        return VoipCallShieldDisposition(
            shouldShieldApplications: true,
            shouldShieldWebDomains: true
        )
    }
}

/// Primary coordinator for FamilyControls, ManagedSettings, DeviceActivity monitoring,
/// single-app CallKit (`CXCallObserver`) active-call exemptions (Upgrade 1),
/// hourly 3–5 minute Quick Pauses (Upgrade 6), and 2-minute single-app Driving Voice unlocks (Upgrade 10).
public final class ScreenTimeManager: NSObject, ObservableObject, CXCallObserverDelegate {
    public static let shared = ScreenTimeManager()
    public static let bypassRelockActivityName = "mtm_bypass_relock"
    public static let pauseRelockActivityName = "mtm_pause_relock"
    public static let drivingRelockActivityName = "mtm_driving_relock"
    
    @Published public private(set) var isAuthorized: Bool = false
    @Published public var activitySelection = FamilyActivitySelection()
    @Published public private(set) var isShieldActive: Bool = false
    @Published public private(set) var isVoipCallActive: Bool = false
    @Published public private(set) var rewardWindowRemainingSeconds: Int = 0
    
    private let managedStore = ManagedSettingsStore()
    private let activityCenter = DeviceActivityCenter()
    private let callObserver = CXCallObserver()
    private var rewardTimer: AnyCancellable?
    private var wasAnySchedulePausedOnLastTick: Bool = false
    private var wasDrivingSingleAppUnlockedOnLastTick: Bool = false
    
    private override init() {
        super.init()
        callObserver.setDelegate(self, queue: .main)
        let activeCall = callObserver.calls.contains { !$0.hasEnded }
        self.isVoipCallActive = activeCall
        if !activeCall {
            AppGroupStorage.shared.clearActiveCallExemptApplicationToken()
        }
        checkAuthorizationStatus()
        loadPersistedSelection()
        startRewardWindowTicker()
    }
    
    // MARK: - CallKit (`CXCallObserverDelegate`) Single-App Active Call Compatibility (Upgrade 1)
    
    public func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        let activeCallPresent = callObserver.calls.contains { !$0.hasEnded }
        let changed = (self.isVoipCallActive != activeCallPresent)
        self.isVoipCallActive = activeCallPresent
        if !activeCallPresent {
            // Immediately revoke any single-app active-call exemption on hang-up!
            AppGroupStorage.shared.clearActiveCallExemptApplicationToken()
        }
        if changed || call.hasEnded {
            evaluateAndApplyShields()
        }
    }
    
    // MARK: - Authorization
    
    public func requestAuthorization() async {
        #if targetEnvironment(simulator)
        await MainActor.run {
            AppGroupConstants.sharedDefaults.set(true, forKey: "mtm_sim_authorized")
            self.isAuthorized = true
        }
        #else
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            await MainActor.run {
                self.isAuthorized = (AuthorizationCenter.shared.authorizationStatus == .approved)
            }
        } catch {
            print("ScreenTimeManager: Authorization failed: \(error.localizedDescription)")
            await MainActor.run {
                self.isAuthorized = false
            }
        }
        #endif
    }
    
    public func checkAuthorizationStatus() {
        #if targetEnvironment(simulator)
        self.isAuthorized = AppGroupConstants.sharedDefaults.bool(forKey: "mtm_sim_authorized")
        #else
        self.isAuthorized = (AuthorizationCenter.shared.authorizationStatus == .approved)
        #endif
    }
    
    // MARK: - Selection Persistence
    
    private func loadPersistedSelection() {
        if let saved = AppGroupStorage.shared.loadFamilyActivitySelection() {
            self.activitySelection = saved
        }
    }
    
    public func updateSelection(_ newSelection: FamilyActivitySelection) {
        self.activitySelection = newSelection
        AppGroupStorage.shared.saveFamilyActivitySelection(newSelection)
        evaluateAndApplyShields()
    }
    
    // MARK: - Shield Evaluation & Application (Single-App Call & Driving Exemptions + Quick Pause Awareness)
    
    public func evaluateAndApplyShields() {
        let storage = AppGroupStorage.shared
        let schedules = storage.loadSchedules()
        let hasActiveWindow = ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: schedules)
        if !hasActiveWindow {
            clearExpiredOrInactiveRewardWindow()
        }
        
        let activeCallPresent = callObserver.calls.contains { !$0.hasEnded }
        self.isVoipCallActive = activeCallPresent
        if !activeCallPresent {
            storage.clearActiveCallExemptApplicationToken()
        }
        
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        let disposition = VoipCallShieldPolicy.evaluate(
            scheduleRequiresShield: decision.shouldShield,
            isInRewardWindow: decision.inRewardWindow,
            hasActiveVoipOrCellularCall: activeCallPresent
        )
        
        if !disposition.shouldShieldApplications && !disposition.shouldShieldWebDomains {
            liftShields()
            return
        }
        
        applyShields(
            activeSchedule: decision.matchedSchedule,
            shieldApplications: disposition.shouldShieldApplications,
            shieldWebDomains: disposition.shouldShieldWebDomains
        )
    }
    
    public func applyShields(
        activeSchedule: MakeTheMostSchedule? = nil,
        shieldApplications: Bool = true,
        shieldWebDomains: Bool = true
    ) {
        let storage = AppGroupStorage.shared
        let now = Date()
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)
        let pauseStates = storage.loadSchedulePauseStates()
        let allSchedules = storage.loadSchedules()
        
        // Only merge shields for schedules that are currently active AND NOT inside a 3–5m Quick Pause
        let currentlyActiveUnpausedSchedules = allSchedules.filter { sched in
            guard ScheduleEvaluator.isScheduleCurrentlyActive(schedule: sched, now: now) else { return false }
            if let pause = pauseStates[sched.id], pause.isCurrentlyPaused(nowMs: nowMs) {
                return false
            }
            return true
        }
        
        let schedule = activeSchedule ?? currentlyActiveUnpausedSchedules.first ?? allSchedules.first
        let schedulesToMerge = currentlyActiveUnpausedSchedules.isEmpty
            ? (schedule.map { [$0] } ?? [])
            : currentlyActiveUnpausedSchedules
        
        var mergedAppSelection = FamilyActivitySelection()
        var mergedWebSelection = FamilyActivitySelection()
        var decodedAnyScheduleTokens = false
        
        for sched in schedulesToMerge {
            if let data = sched.selectionTokenData,
               let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
                decodedAnyScheduleTokens = true
                mergedAppSelection.applicationTokens.formUnion(decoded.applicationTokens)
                mergedAppSelection.categoryTokens.formUnion(decoded.categoryTokens)
                mergedWebSelection.webDomainTokens.formUnion(decoded.webDomainTokens)
                mergedWebSelection.categoryTokens.formUnion(decoded.categoryTokens)
            }
        }
        let effectiveAppSelection: FamilyActivitySelection = decodedAnyScheduleTokens ? mergedAppSelection : activitySelection
        let effectiveWebSelection: FamilyActivitySelection = decodedAnyScheduleTokens ? mergedWebSelection : activitySelection
        
        // Build single-app exemptions (at most 1 active-call app token + at most 1 2-min driving messaging/email token)
        var exemptAppTokens = Set<ApplicationToken>()
        if callObserver.calls.contains(where: { !$0.hasEnded }),
           let activeCallToken = storage.loadActiveCallExemptApplicationToken() {
            exemptAppTokens.insert(activeCallToken)
        }
        if let drivingUnlock = storage.loadActiveDrivingSingleAppUnlock(nowMs: nowMs),
           let tokenData = drivingUnlock.tokenData,
           let drivingToken = try? JSONDecoder().decode(ApplicationToken.self, from: tokenData) {
            exemptAppTokens.insert(drivingToken)
        }
        
        let customDomains: Set<WebDomain> = Set(
            schedulesToMerge
                .flatMap { $0.targetConfigs }
                .filter { $0.isUrl && !$0.identifier.isEmpty }
                .map { WebDomain(domain: $0.identifier) }
        )
        
        #if !targetEnvironment(simulator)
        guard !effectiveAppSelection.applicationTokens.isEmpty ||
              !effectiveAppSelection.categoryTokens.isEmpty ||
              !effectiveWebSelection.webDomainTokens.isEmpty ||
              !customDomains.isEmpty else {
            return
        }
        #endif
        
        let shieldConfig: SharedShieldConfig
        if schedule?.defaultAction == .motivationCard,
           let card = schedule?.defaultMotivationCards.randomElement() {
            shieldConfig = SharedShieldConfig(
                title: "Make The Most of this time",
                scriptureText: "\"\(card)\"\nPause and do this restorative habit instead.",
                scriptureReference: schedule?.name ?? "Motivation Card",
                swapAppButtonTitle: "I'll Do This Now",
                swapAppUrlScheme: "\(AppGroupConstants.appUrlScheme)://redirect",
                challengeButtonTitle: "Bypass via \(schedule?.challengeCategory.displayName ?? "Challenge")"
            )
        } else {
            let swapLabel = schedule?.swapAppLabel ?? "YouVersion Bible"
            shieldConfig = SharedShieldConfig(
                title: "Habit Redirection",
                scriptureText: "MakeTheMost is redirecting you to \(swapLabel) to help you stay more productive and purposeful.",
                scriptureReference: schedule?.name ?? "Habit Redirection",
                swapAppButtonTitle: "Open \(swapLabel)",
                swapAppUrlScheme: schedule?.swapAppUrl ?? AppGroupConstants.defaultSwapAppUrl,
                challengeButtonTitle: "Bypass via \(schedule?.challengeCategory.displayName ?? "Challenge")"
            )
        }
        storage.updateShieldConfig(shieldConfig)
        
        #if !targetEnvironment(simulator)
        if shieldApplications {
            let shieldedApps = effectiveAppSelection.applicationTokens.subtracting(exemptAppTokens)
            managedStore.shield.applications = shieldedApps.isEmpty ? nil : shieldedApps
            if effectiveAppSelection.categoryTokens.isEmpty {
                managedStore.shield.applicationCategories = nil
            } else {
                managedStore.shield.applicationCategories = .specific(
                    effectiveAppSelection.categoryTokens,
                    except: exemptAppTokens
                )
            }
        } else {
            managedStore.shield.applications = nil
            managedStore.shield.applicationCategories = nil
        }
        
        // Web domains ALWAYS remain shielded during calls and driving single-app checks
        if shieldWebDomains {
            managedStore.shield.webDomains = effectiveWebSelection.webDomainTokens.isEmpty ? nil : effectiveWebSelection.webDomainTokens
            if effectiveWebSelection.categoryTokens.isEmpty {
                managedStore.shield.webDomainCategories = nil
            } else {
                managedStore.shield.webDomainCategories = .specific(effectiveWebSelection.categoryTokens)
            }
            if customDomains.isEmpty {
                managedStore.webContent.blockedByFilter = nil
            } else {
                managedStore.webContent.blockedByFilter = .specific(customDomains)
            }
        } else {
            managedStore.shield.webDomains = nil
            managedStore.shield.webDomainCategories = nil
            managedStore.webContent.blockedByFilter = nil
        }
        #endif
        
        DispatchQueue.main.async {
            self.isShieldActive = shieldApplications || shieldWebDomains
        }
    }
    
    public func liftShields() {
        #if !targetEnvironment(simulator)
        managedStore.shield.applications = nil
        managedStore.shield.applicationCategories = nil
        managedStore.shield.webDomains = nil
        managedStore.shield.webDomainCategories = nil
        managedStore.webContent.blockedByFilter = nil
        #endif
        
        DispatchQueue.main.async {
            self.isShieldActive = false
        }
    }
    
    // MARK: - Trigger 3: 15-Minute Bypass, 3–5m Quick Pause, & 2-Min Single-App Driving Relock
    
    public func activate15MinuteRewardWindow() {
        let schedules = AppGroupStorage.shared.loadSchedules()
        guard ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: schedules) else {
            clearExpiredOrInactiveRewardWindow()
            liftShields()
            return
        }
        AppGroupStorage.shared.grant15MinuteRewardWindow()
        liftShields()
        let expiryDate = Date().addingTimeInterval(AppGroupConstants.defaultRewardWindowSeconds)
        scheduleOneShotBackgroundRelock(activityName: Self.bypassRelockActivityName, at: expiryDate)
        startRewardWindowTicker()
    }
    
    /// Upgrade 6: Immediately applies the 3-min or 5-min Quick Pause and schedules automatic re-shielding at `untilMs`.
    public func activateQuickPause(untilMs: Int64) {
        wasAnySchedulePausedOnLastTick = true
        evaluateAndApplyShields()
        let expiryDate = Date(timeIntervalSince1970: Double(untilMs) / 1000.0)
        scheduleOneShotBackgroundRelock(activityName: Self.pauseRelockActivityName, at: expiryDate)
        startRewardWindowTicker()
    }
    
    /// Upgrade 10: Unshields ONLY the single intercepted messaging/email `ApplicationToken` for 2 minutes
    /// while keeping all other blocked apps, categories, and websites shielded, auto-reshielding at 2:00.
    public func activate2MinuteDrivingSingleAppUnlock(targetName: String) {
        let storage = AppGroupStorage.shared
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let expiresAtMs = nowMs + Int64(ChallengeEngine.drivingVoiceUnlockMinutes * 60 * 1000)
        let tokenData = storage.loadLastInterceptedApplicationToken().flatMap { try? JSONEncoder().encode($0) }
        
        storage.saveDrivingSingleAppUnlock(
            AppGroupStorage.DrivingSingleAppUnlock(
                tokenData: tokenData,
                targetName: targetName,
                expiresAtMs: expiresAtMs
            )
        )
        wasDrivingSingleAppUnlockedOnLastTick = true
        evaluateAndApplyShields()
        
        let expiryDate = Date(timeIntervalSince1970: Double(expiresAtMs) / 1000.0)
        scheduleOneShotBackgroundRelock(activityName: Self.drivingRelockActivityName, at: expiryDate)
        startRewardWindowTicker()
    }
    
    public func clearExpiredOrInactiveRewardWindow() {
        AppGroupStorage.shared.clearActiveBypasses()
        #if !targetEnvironment(simulator)
        activityCenter.stopMonitoring([DeviceActivityName(Self.bypassRelockActivityName)])
        #endif
        if Thread.isMainThread {
            self.rewardWindowRemainingSeconds = 0
        } else {
            DispatchQueue.main.async {
                self.rewardWindowRemainingSeconds = 0
            }
        }
    }
    
    /// Schedules a one-shot `DeviceActivitySchedule` whose `intervalDidStart` fires at `expiryDate`
    /// (with a 20-minute window length to satisfy Apple's >=15-minute interval requirement) so
    /// `DeviceActivityMonitorExtension` wakes in the background and re-applies `ManagedSettingsStore` shields.
    private func scheduleOneShotBackgroundRelock(activityName: String, at expiryDate: Date) {
        #if !targetEnvironment(simulator)
        let relockName = DeviceActivityName(activityName)
        activityCenter.stopMonitoring([relockName])
        
        let windowEndDate = expiryDate.addingTimeInterval(20 * 60)
        let calendar = Calendar.current
        let startComps = calendar.dateComponents([.hour, .minute, .second], from: expiryDate)
        let endComps = calendar.dateComponents([.hour, .minute, .second], from: windowEndDate)
        
        let relockSchedule = DeviceActivitySchedule(
            intervalStart: startComps,
            intervalEnd: endComps,
            repeats: false
        )
        
        do {
            try activityCenter.startMonitoring(relockName, during: relockSchedule)
        } catch {
            print("ScreenTimeManager: Failed to schedule relock monitor (\(activityName)): \(error.localizedDescription)")
        }
        #endif
    }
    
    private func startRewardWindowTicker() {
        rewardTimer?.cancel()
        rewardTimer = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                let storage = AppGroupStorage.shared
                let schedules = storage.loadSchedules()
                if !ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: schedules) {
                    if self.rewardWindowRemainingSeconds > 0 || storage.isRewardWindowActive() {
                        self.clearExpiredOrInactiveRewardWindow()
                        self.liftShields()
                    }
                    self.wasAnySchedulePausedOnLastTick = false
                    self.wasDrivingSingleAppUnlockedOnLastTick = false
                    return
                }
                
                let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
                
                // 1. Check 15-minute bypass expiry
                let wasRewarded = self.rewardWindowRemainingSeconds > 0
                let remaining = storage.remainingRewardSeconds()
                self.rewardWindowRemainingSeconds = remaining
                let rewardJustExpired = (wasRewarded && remaining <= 0)
                
                // 2. Check 3–5 minute Quick Pause expiry
                let pauseStates = storage.loadSchedulePauseStates()
                let isAnyPausedNow = schedules.contains { sched in
                    pauseStates[sched.id]?.isCurrentlyPaused(nowMs: nowMs) == true
                }
                let pauseJustExpired = (self.wasAnySchedulePausedOnLastTick && !isAnyPausedNow)
                self.wasAnySchedulePausedOnLastTick = isAnyPausedNow
                
                // 3. Check 2-minute Driving Voice single-app unlock expiry
                let isDrivingUnlockedNow = (storage.loadActiveDrivingSingleAppUnlock(nowMs: nowMs) != nil)
                let drivingJustExpired = (self.wasDrivingSingleAppUnlockedOnLastTick && !isDrivingUnlockedNow)
                self.wasDrivingSingleAppUnlockedOnLastTick = isDrivingUnlockedNow
                
                if rewardJustExpired || pauseJustExpired || drivingJustExpired {
                    self.evaluateAndApplyShields()
                }
            }
    }
    
    // MARK: - Trigger 2: DeviceActivity Schedule Registration (Active Mid-Session Shielding)
    
    public func registerSchedulesWithDeviceActivity(schedules: [MakeTheMostSchedule]) {
        #if !targetEnvironment(simulator)
        let existingNames = schedules.map { DeviceActivityName($0.id) }
        if !existingNames.isEmpty {
            activityCenter.stopMonitoring(existingNames)
        }
        
        for schedule in schedules where schedule.isEnabled {
            let startComps = DateComponents(
                hour: schedule.startTimeMinutes / 60,
                minute: schedule.startTimeMinutes % 60
            )
            let endComps = DateComponents(
                hour: schedule.endTimeMinutes / 60,
                minute: schedule.endTimeMinutes % 60
            )
            
            let activitySchedule = DeviceActivitySchedule(
                intervalStart: startComps,
                intervalEnd: endComps,
                repeats: true
            )
            
            do {
                try activityCenter.startMonitoring(DeviceActivityName(schedule.id), during: activitySchedule)
            } catch {
                print("ScreenTimeManager: Failed to register schedule \(schedule.name): \(error.localizedDescription)")
            }
        }
        #endif
    }
}
