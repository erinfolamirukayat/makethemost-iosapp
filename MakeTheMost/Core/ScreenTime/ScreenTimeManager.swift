import Foundation
import Combine
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Primary coordinator for FamilyControls, ManagedSettings, and DeviceActivity monitoring.
/// Implements all 3 blocking triggers including exact 15:00 background re-lock.
public final class ScreenTimeManager: ObservableObject {
    public static let shared = ScreenTimeManager()
    public static let bypassRelockActivityName = "mtm_bypass_relock"
    
    @Published public private(set) var isAuthorized: Bool = false
    @Published public var activitySelection = FamilyActivitySelection()
    @Published public private(set) var isShieldActive: Bool = false
    @Published public private(set) var rewardWindowRemainingSeconds: Int = 0
    
    private let managedStore = ManagedSettingsStore()
    private let activityCenter = DeviceActivityCenter()
    private var rewardTimer: AnyCancellable?
    
    private init() {
        checkAuthorizationStatus()
        loadPersistedSelection()
        startRewardWindowTicker()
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
    
    // MARK: - Shield Evaluation & Application (Trigger 1: Active Schedule)
    
    public func evaluateAndApplyShields() {
        let schedules = AppGroupStorage.shared.loadSchedules()
        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: schedules)
        
        if decision.inRewardWindow {
            liftShields()
            return
        }
        
        if decision.shouldShield {
            applyShields(activeSchedule: decision.matchedSchedule)
        } else {
            liftShields()
        }
    }
    
    public func applyShields(activeSchedule: MakeTheMostSchedule? = nil) {
        let schedule = activeSchedule ?? AppGroupStorage.shared.loadSchedules().first
        
        // Build custom web domain set from schedule's URL targets
        let customDomains: Set<WebDomain> = Set(
            (schedule?.targetConfigs ?? [])
                .filter { $0.isUrl && !$0.identifier.isEmpty }
                .map { WebDomain(domain: $0.identifier) }
        )
        
        #if !targetEnvironment(simulator)
        guard !activitySelection.applicationTokens.isEmpty ||
              !activitySelection.categoryTokens.isEmpty ||
              !activitySelection.webDomainTokens.isEmpty ||
              !customDomains.isEmpty else {
            return
        }
        #endif
        
        let shieldConfig: SharedShieldConfig
        if schedule?.defaultAction == .motivationCard,
           let card = schedule?.defaultMotivationCards.randomElement() {
            shieldConfig = SharedShieldConfig(
                title: "Make The Most of this time",
                scriptureText: card,
                scriptureReference: schedule?.name ?? "Motivation Card",
                swapAppButtonTitle: "I'll Focus Now",
                swapAppUrlScheme: "\(AppGroupConstants.appUrlScheme)://redirect",
                challengeButtonTitle: "Bypass Challenge"
            )
        } else {
            let randomPrompt = NkjvScriptureLibrary.randomPrompt(difficulty: .easy)
            let swapLabel = schedule?.swapAppLabel ?? "YouVersion Bible"
            shieldConfig = SharedShieldConfig(
                title: "MakeTheMost",
                scriptureText: randomPrompt.text,
                scriptureReference: randomPrompt.reference,
                swapAppButtonTitle: "Swap to \(swapLabel)",
                swapAppUrlScheme: schedule?.swapAppUrl ?? AppGroupConstants.defaultSwapAppUrl,
                challengeButtonTitle: "Bypass Challenge"
            )
        }
        AppGroupStorage.shared.updateShieldConfig(shieldConfig)
        
        #if !targetEnvironment(simulator)
        managedStore.shield.applications = activitySelection.applicationTokens.isEmpty ? nil : activitySelection.applicationTokens
        managedStore.shield.applicationCategories = activitySelection.categoryTokens.isEmpty
            ? nil
            : ShieldSettings.ActivityCategoryPolicy.specific(activitySelection.categoryTokens)
        let combinedWebDomains = activitySelection.webDomainTokens.union(customDomains)
        managedStore.shield.webDomains = combinedWebDomains.isEmpty ? nil : combinedWebDomains
        #endif
        
        DispatchQueue.main.async {
            self.isShieldActive = true
        }
    }
    
    public func liftShields() {
        #if !targetEnvironment(simulator)
        managedStore.shield.applications = nil
        managedStore.shield.applicationCategories = nil
        managedStore.shield.webDomains = nil
        #endif
        
        DispatchQueue.main.async {
            self.isShieldActive = false
        }
    }
    
    // MARK: - Trigger 3: 15-Minute Bypass & Exact 15:00 Background Re-Lock
    
    public func activate15MinuteRewardWindow() {
        AppGroupStorage.shared.grant15MinuteRewardWindow()
        liftShields()
        scheduleExact15MinuteBackgroundRelock()
        startRewardWindowTicker()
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
        // Stop all schedule monitors except an active 15-min bypass relock monitor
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
