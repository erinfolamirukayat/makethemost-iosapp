import Foundation
import Combine
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Primary coordinator for FamilyControls, ManagedSettings, and DeviceActivity monitoring.
public final class ScreenTimeManager: ObservableObject {
    public static let shared = ScreenTimeManager()
    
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
            print("ScreenTimeManager: Authorization failed with error: \(error.localizedDescription)")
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
    
    // MARK: - Shield Management
    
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
        #if !targetEnvironment(simulator)
        guard !activitySelection.applicationTokens.isEmpty ||
              !activitySelection.categoryTokens.isEmpty ||
              !activitySelection.webDomainTokens.isEmpty else {
            return
        }
        #endif
        
        let schedule = activeSchedule ?? AppGroupStorage.shared.loadSchedules().first
        let shieldConfig: SharedShieldConfig
        if schedule?.defaultAction == .motivationCard,
           let card = schedule?.defaultMotivationCards.randomElement() {
            shieldConfig = SharedShieldConfig(
                title: "Mindful Pause",
                scriptureText: card,
                scriptureReference: schedule?.name ?? "MakeTheMost",
                swapAppButtonTitle: "Stay Focused",
                swapAppUrlScheme: schedule?.swapAppUrl ?? AppGroupConstants.defaultSwapAppUrl,
                challengeButtonTitle: "15-Min Bypass Challenge"
            )
        } else {
            let randomPrompt = NkjvScriptureLibrary.randomPrompt(difficulty: .easy)
            let swapLabel = schedule?.swapAppLabel ?? "Bible App"
            shieldConfig = SharedShieldConfig(
                title: "MakeTheMost",
                scriptureText: randomPrompt.text,
                scriptureReference: randomPrompt.reference,
                swapAppButtonTitle: "Open \(swapLabel)",
                swapAppUrlScheme: schedule?.swapAppUrl ?? AppGroupConstants.defaultSwapAppUrl,
                challengeButtonTitle: "15-Min Bypass Challenge"
            )
        }
        AppGroupStorage.shared.updateShieldConfig(shieldConfig)
        
        #if !targetEnvironment(simulator)
        managedStore.shield.applications = activitySelection.applicationTokens
        managedStore.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(activitySelection.categoryTokens)
        managedStore.shield.webDomains = activitySelection.webDomainTokens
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
    
    // MARK: - 15-Minute Reward Window
    
    public func activate15MinuteRewardWindow() {
        AppGroupStorage.shared.grant15MinuteRewardWindow()
        liftShields()
        startRewardWindowTicker()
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
                    self.evaluateAndApplyShields()
                }
            }
    }
    
    // MARK: - DeviceActivity Monitoring Schedule Registration
    
    public func registerSchedulesWithDeviceActivity(schedules: [MakeTheMostSchedule]) {
        #if !targetEnvironment(simulator)
        activityCenter.stopMonitoring()
        
        for schedule in schedules where schedule.isEnabled {
            let startHour = schedule.startTimeMinutes / 60
            let startMinute = schedule.startTimeMinutes % 60
            let endHour = schedule.endTimeMinutes / 60
            let endMinute = schedule.endTimeMinutes % 60
            
            let startComponents = DateComponents(hour: startHour, minute: startMinute)
            let endComponents = DateComponents(hour: endHour, minute: endMinute)
            
            let activitySchedule = DeviceActivitySchedule(
                intervalStart: startComponents,
                intervalEnd: endComponents,
                repeats: true
            )
            
            let activityName = DeviceActivityName(schedule.id)
            do {
                try activityCenter.startMonitoring(activityName, during: activitySchedule)
            } catch {
                print("Failed to register schedule with DeviceActivityCenter: \(error)")
            }
        }
        #endif
    }
}
