import Foundation
import Combine
import CallKit
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Pure policy evaluator for VoIP / CallKit active-call compatibility:
/// - System `CallKit` (`InCallService`) incoming/active call controls (Answer, Hang Up, Speakerphone, Bluetooth)
///   already run outside app shields at the iOS system level.
/// - In addition, if the user switches into a VoIP call app (WhatsApp, Instagram, Messenger, Telegram) during
///   an active or incoming call (`hasActiveVoipOrCellularCall == true`), app shields are temporarily suspended
///   so in-app call controls work seamlessly, while **web domain shields stay enforced** so browsers remain blocked.
/// - Immediately upon call hang-up (`hasActiveVoipOrCellularCall == false`), full app shields re-lock automatically.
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
        guard scheduleRequiresShield, !isInRewardWindow else {
            return VoipCallShieldDisposition(
                shouldShieldApplications: false,
                shouldShieldWebDomains: false
            )
        }

        if hasActiveVoipOrCellularCall {
            // Allow in-app VoIP call controls (Speakerphone / Bluetooth / Video) while keeping web domains blocked
            return VoipCallShieldDisposition(
                shouldShieldApplications: false,
                shouldShieldWebDomains: true
            )
        }

        return VoipCallShieldDisposition(
            shouldShieldApplications: true,
            shouldShieldWebDomains: true
        )
    }
}

/// Primary coordinator for FamilyControls, ManagedSettings, DeviceActivity monitoring,
/// and CallKit (`CXCallObserver`) active VoIP call compatibility.
/// Implements all 3 blocking triggers including exact 15:00 background re-lock + instant VoIP hang-up re-lock.
public final class ScreenTimeManager: NSObject, ObservableObject, CXCallObserverDelegate {
    public static let shared = ScreenTimeManager()
    public static let bypassRelockActivityName = "mtm_bypass_relock"
    
    @Published public private(set) var isAuthorized: Bool = false
    @Published public var activitySelection = FamilyActivitySelection()
    @Published public private(set) var isShieldActive: Bool = false
    @Published public private(set) var isVoipCallActive: Bool = false
    @Published public private(set) var rewardWindowRemainingSeconds: Int = 0
    
    private let managedStore = ManagedSettingsStore()
    private let activityCenter = DeviceActivityCenter()
    private let callObserver = CXCallObserver()
    private var rewardTimer: AnyCancellable?
    
    private override init() {
        super.init()
        callObserver.setDelegate(self, queue: .main)
        self.isVoipCallActive = callObserver.calls.contains { !$0.hasEnded }
        checkAuthorizationStatus()
        loadPersistedSelection()
        startRewardWindowTicker()
    }
    
    // MARK: - CallKit (`CXCallObserverDelegate`) Active VoIP Call Compatibility
    
    public func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        let activeCallPresent = callObserver.calls.contains { !$0.hasEnded }
        let changed = (self.isVoipCallActive != activeCallPresent)
        self.isVoipCallActive = activeCallPresent
        if changed || call.hasEnded {
            // Immediately suspend app shields during an active VoIP call OR immediately re-lock on hang-up!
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
    
    // MARK: - Shield Evaluation & Application (Trigger 1 + CallKit VoIP Awareness)
    
    public func evaluateAndApplyShields() {
        let schedules = AppGroupStorage.shared.loadSchedules()
        let hasActiveWindow = ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: schedules)
        if !hasActiveWindow {
            clearExpiredOrInactiveRewardWindow()
        }
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        let activeCallPresent = callObserver.calls.contains { !$0.hasEnded }
        self.isVoipCallActive = activeCallPresent
        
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
        let allSchedules = storage.loadSchedules()
        let currentlyActiveSchedules = allSchedules.filter { ScheduleEvaluator.isScheduleCurrentlyActive(schedule: $0) }
        let schedule = activeSchedule ?? currentlyActiveSchedules.first ?? allSchedules.first
        
        // Merge per-schedule FamilyActivitySelection tokens strictly across currently active schedules.
        // Crucial UX Rule: Schedules using Direct App Swap + Apple Shortcuts (`usesShortcutsAutoSwap` or `isShortcutsAutoSwapEnabled`)
        // do NOT apply Apple's ugly default Screen Time app shield (`shield.applications`) because Apple Shortcuts handles
        // 0-tap app launch interception directly into MakeTheMost's clean 5s Redirection screen!
        // Website domain blocking (`webContent.blockedByFilter` / `shield.webDomains`) ALWAYS stays active.
        let schedulesToMerge = currentlyActiveSchedules.isEmpty
            ? (schedule.map { [$0] } ?? [])
            : currentlyActiveSchedules
        
        var mergedAppSelection = FamilyActivitySelection()
        var mergedWebSelection = FamilyActivitySelection()
        var decodedAnyScheduleTokens = false
        let globalShortcutsOn = storage.isShortcutsAutoSwapEnabled
        
        for sched in schedulesToMerge {
            let skipAppShieldForShortcuts = (sched.defaultAction == .directAppSwap) && (sched.usesShortcutsAutoSwap || globalShortcutsOn)
            if let data = sched.selectionTokenData,
               let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
                decodedAnyScheduleTokens = true
                if !skipAppShieldForShortcuts {
                    mergedAppSelection.applicationTokens.formUnion(decoded.applicationTokens)
                    mergedAppSelection.categoryTokens.formUnion(decoded.categoryTokens)
                }
                mergedWebSelection.webDomainTokens.formUnion(decoded.webDomainTokens)
                mergedWebSelection.categoryTokens.formUnion(decoded.categoryTokens)
            }
        }
        let allSkipAppShield = !schedulesToMerge.isEmpty && schedulesToMerge.allSatisfy {
            ($0.defaultAction == .directAppSwap) && ($0.usesShortcutsAutoSwap || globalShortcutsOn)
        }
        let effectiveAppSelection: FamilyActivitySelection = decodedAnyScheduleTokens
            ? mergedAppSelection
            : (allSkipAppShield ? FamilyActivitySelection() : activitySelection)
        let effectiveWebSelection: FamilyActivitySelection = decodedAnyScheduleTokens ? mergedWebSelection : activitySelection
        
        // Build custom web domain set strictly from currently active schedules' URL targets
        let customDomains: Set<WebDomain> = Set(
            schedulesToMerge
                .flatMap { $0.targetConfigs }
                .filter { $0.isUrl && !$0.identifier.isEmpty }
                .map { WebDomain(domain: $0.identifier) }
        )
        
        #if !targetEnvironment(simulator)
        guard allSkipAppShield ||
              !effectiveAppSelection.applicationTokens.isEmpty ||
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
        AppGroupStorage.shared.updateShieldConfig(shieldConfig)
        
        #if !targetEnvironment(simulator)
        if shieldApplications {
            managedStore.shield.applications = effectiveAppSelection.applicationTokens.isEmpty ? nil : effectiveAppSelection.applicationTokens
            if effectiveAppSelection.categoryTokens.isEmpty {
                managedStore.shield.applicationCategories = nil
            } else {
                managedStore.shield.applicationCategories = .specific(effectiveAppSelection.categoryTokens)
            }
        } else {
            managedStore.shield.applications = nil
            managedStore.shield.applicationCategories = nil
        }
        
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
    
    // MARK: - Trigger 3: 15-Minute Bypass & Exact 15:00 Background Re-Lock
    
    public func activate15MinuteRewardWindow() {
        let schedules = AppGroupStorage.shared.loadSchedules()
        guard ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: schedules) else {
            clearExpiredOrInactiveRewardWindow()
            liftShields()
            return
        }
        AppGroupStorage.shared.grant15MinuteRewardWindow()
        liftShields()
        scheduleExact15MinuteBackgroundRelock()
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
    
    /// Schedules a DeviceActivitySchedule starting at exact minute 15:00 so DeviceActivityMonitorExtension
    /// wakes in the background and immediately re-applies ManagedSettingsStore shields even while the user
    /// is actively inside the unshielded app.
    private func scheduleExact15MinuteBackgroundRelock() {
        #if !targetEnvironment(simulator)
        let relockName = DeviceActivityName(Self.bypassRelockActivityName)
        activityCenter.stopMonitoring([relockName])
        
        let expiryDate = Date().addingTimeInterval(AppGroupConstants.defaultRewardWindowSeconds)
        // Interval must be >= 15m per Apple DeviceActivityCenter rules; intervalDidStart fires at exact expiryDate!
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
            print("ScreenTimeManager: Failed to schedule 15-min relock monitor: \(error.localizedDescription)")
        }
        #endif
    }
    
    private func startRewardWindowTicker() {
        rewardTimer?.cancel()
        rewardTimer = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                let schedules = AppGroupStorage.shared.loadSchedules()
                if !ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: schedules) {
                    if self.rewardWindowRemainingSeconds > 0 || AppGroupStorage.shared.isRewardWindowActive() {
                        self.clearExpiredOrInactiveRewardWindow()
                        self.liftShields()
                    }
                    return
                }
                
                let wasRewarded = self.rewardWindowRemainingSeconds > 0
                let remaining = AppGroupStorage.shared.remainingRewardSeconds()
                self.rewardWindowRemainingSeconds = remaining
                
                if wasRewarded && remaining <= 0 {
                    // Exact app-side re-lock at 15:00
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
