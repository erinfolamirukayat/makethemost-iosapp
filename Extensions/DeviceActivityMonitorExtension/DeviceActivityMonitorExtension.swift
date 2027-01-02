import Foundation
import CallKit
import DeviceActivity
import ManagedSettings
import FamilyControls

/// Background extension handling:
/// - Trigger 2: Schedule becoming active while user is already inside a distracting app
/// - Trigger 3: Exact background re-lock when a 15-minute bypass (`"mtm_bypass_relock"`),
///   3–5 minute Quick Pause (`"mtm_pause_relock"`), or 2-minute single-app Driving Voice check (`"mtm_driving_relock"`) expires
/// - Window-End Promotion: `storage.loadSchedules()` automatically promotes any due `pendingNextDaySchedule` or `pendingDelete`
public class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    private let managedStore = ManagedSettingsStore()
    private static let helperRelockNames: Set<String> = [
        "mtm_bypass_relock",
        "mtm_pause_relock",
        "mtm_driving_relock"
    ]
    
    public override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        
        let storage = AppGroupStorage.shared
        // Calling loadSchedules() also auto-promotes any due window-end staged schedule edits/deletions!
        let schedules = storage.loadSchedules()
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let pauseStates = storage.loadSchedulePauseStates()
        
        if Self.helperRelockNames.contains(activity.rawValue) {
            if storage.isRewardWindowActive() {
                return
            }
            let hasActiveUnpaused = schedules.contains { isScheduleActiveAndUnpausedNow($0, pauseStates: pauseStates, nowMs: nowMs) }
            if hasActiveUnpaused {
                applyCurrentShields(storage: storage, schedules: schedules, pauseStates: pauseStates, nowMs: nowMs)
            } else {
                clearAllShields()
            }
            return
        }
        
        // Normal schedule interval started: skip only if currently inside an unexpired 15-minute bypass
        if storage.isRewardWindowActive() {
            return
        }
        
        applyCurrentShields(storage: storage, schedules: schedules, pauseStates: pauseStates, nowMs: nowMs)
    }
    
    public override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        
        // Ignore the end of the 20-minute helper relock intervals
        if Self.helperRelockNames.contains(activity.rawValue) {
            return
        }
        
        let storage = AppGroupStorage.shared
        // Auto-promotes any staged relaxing edit or staged deletion that became effective at window end!
        let schedules = storage.loadSchedules()
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let pauseStates = storage.loadSchedulePauseStates()
        
        if storage.isRewardWindowActive() {
            return
        }
        
        let remainingActive = schedules.filter {
            $0.id != activity.rawValue && isScheduleActiveAndUnpausedNow($0, pauseStates: pauseStates, nowMs: nowMs)
        }
        
        if remainingActive.isEmpty {
            clearAllShields()
        } else {
            applyCurrentShields(storage: storage, schedules: remainingActive, pauseStates: pauseStates, nowMs: nowMs)
        }
    }
    
    private func clearAllShields() {
        managedStore.shield.applications = nil
        managedStore.shield.applicationCategories = nil
        managedStore.shield.webDomains = nil
        managedStore.shield.webDomainCategories = nil
        managedStore.webContent.blockedByFilter = nil
    }
    
    private func applyCurrentShields(
        storage: AppGroupStorage,
        schedules: [MakeTheMostSchedule],
        pauseStates: [String: SchedulePauseState],
        nowMs: Int64
    ) {
        let activeSchedules = schedules.filter { isScheduleActiveAndUnpausedNow($0, pauseStates: pauseStates, nowMs: nowMs) }
        guard !activeSchedules.isEmpty else {
            clearAllShields()
            return
        }
        
        let hasActiveCall = CXCallObserver().calls.contains { !$0.hasEnded }
        if !hasActiveCall {
            storage.clearActiveCallExemptApplicationToken()
        }
        
        var exemptAppTokens = Set<ApplicationToken>()
        if hasActiveCall, let activeCallToken = storage.loadActiveCallExemptApplicationToken() {
            exemptAppTokens.insert(activeCallToken)
        }
        if let drivingUnlock = storage.loadActiveDrivingSingleAppUnlock(nowMs: nowMs),
           let tokenData = drivingUnlock.tokenData,
           let drivingToken = try? JSONDecoder().decode(ApplicationToken.self, from: tokenData) {
            exemptAppTokens.insert(drivingToken)
        }
        
        let customDomains: Set<WebDomain> = Set(
            activeSchedules
                .flatMap { $0.targetConfigs }
                .filter { $0.isUrl && !$0.identifier.isEmpty }
                .map { WebDomain(domain: $0.identifier) }
        )
        
        var mergedAppSelection = FamilyActivitySelection()
        var mergedWebSelection = FamilyActivitySelection()
        var decodedAny = false
        
        for sched in activeSchedules {
            if let data = sched.selectionTokenData,
               let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
                decodedAny = true
                mergedAppSelection.applicationTokens.formUnion(decoded.applicationTokens)
                mergedAppSelection.categoryTokens.formUnion(decoded.categoryTokens)
                mergedWebSelection.webDomainTokens.formUnion(decoded.webDomainTokens)
                mergedWebSelection.categoryTokens.formUnion(decoded.categoryTokens)
            }
        }
        
        if decodedAny {
            let shieldedApps = mergedAppSelection.applicationTokens.subtracting(exemptAppTokens)
            managedStore.shield.applications = shieldedApps.isEmpty ? nil : shieldedApps
            if mergedAppSelection.categoryTokens.isEmpty {
                managedStore.shield.applicationCategories = nil
            } else {
                managedStore.shield.applicationCategories = .specific(
                    mergedAppSelection.categoryTokens,
                    except: exemptAppTokens
                )
            }
            if mergedWebSelection.categoryTokens.isEmpty {
                managedStore.shield.webDomainCategories = nil
            } else {
                managedStore.shield.webDomainCategories = .specific(mergedWebSelection.categoryTokens)
            }
            managedStore.shield.webDomains = mergedWebSelection.webDomainTokens.isEmpty ? nil : mergedWebSelection.webDomainTokens
        } else if let selection = storage.loadFamilyActivitySelection() {
            let shieldedApps = selection.applicationTokens.subtracting(exemptAppTokens)
            managedStore.shield.applications = shieldedApps.isEmpty ? nil : shieldedApps
            if selection.categoryTokens.isEmpty {
                managedStore.shield.applicationCategories = nil
            } else {
                managedStore.shield.applicationCategories = .specific(
                    selection.categoryTokens,
                    except: exemptAppTokens
                )
            }
            managedStore.shield.webDomainCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
            managedStore.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        } else {
            managedStore.shield.applications = nil
            managedStore.shield.applicationCategories = nil
            managedStore.shield.webDomains = nil
            managedStore.shield.webDomainCategories = nil
        }
        
        if customDomains.isEmpty {
            managedStore.webContent.blockedByFilter = nil
        } else {
            managedStore.webContent.blockedByFilter = .specific(customDomains)
        }
    }
    
    private func isScheduleActiveAndUnpausedNow(
        _ schedule: MakeTheMostSchedule,
        pauseStates: [String: SchedulePauseState],
        nowMs: Int64
    ) -> Bool {
        guard schedule.isEnabled else { return false }
        if let pause = pauseStates[schedule.id], pause.isCurrentlyPaused(nowMs: nowMs) {
            return false
        }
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
}
