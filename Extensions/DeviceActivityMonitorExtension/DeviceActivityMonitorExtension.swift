import Foundation
import DeviceActivity
import ManagedSettings
import FamilyControls

/// Background extension handling:
/// - Trigger 2: Schedule becoming active while user is already inside a distracting app
/// - Trigger 3: Exact re-lock when the 15-minute challenge bypass elapses ("mtm_bypass_relock")
public class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    private let managedStore = ManagedSettingsStore()
    
    public override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        
        let storage = AppGroupStorage.shared
        let schedules = storage.loadSchedules()
        
        if activity.rawValue == "mtm_bypass_relock" {
            // 15-minute bypass window just elapsed: clear expired bypasses and re-shield if any schedule is active!
            let hasActiveSchedule = schedules.contains { isScheduleActiveNow($0) }
            guard hasActiveSchedule else { return }
            applyCurrentShields(storage: storage, schedules: schedules)
            return
        }
        
        // Normal schedule interval started: skip only if currently inside an unexpired 15-minute bypass
        if storage.isRewardWindowActive() {
            return
        }
        
        applyCurrentShields(storage: storage, schedules: schedules)
    }
    
    public override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        
        // Ignore the end of the one-shot 15-min relock helper interval
        if activity.rawValue == "mtm_bypass_relock" {
            return
        }
        
        let storage = AppGroupStorage.shared
        let schedules = storage.loadSchedules()
        let stillHasActiveSchedule = schedules.contains { $0.id != activity.rawValue && isScheduleActiveNow($0) }
        
        if !stillHasActiveSchedule {
            managedStore.shield.applications = nil
            managedStore.shield.applicationCategories = nil
            managedStore.shield.webDomains = nil
            managedStore.shield.webDomainCategories = nil
            managedStore.webContent.blockedByFilter = nil
        }
    }
    
    private func applyCurrentShields(storage: AppGroupStorage, schedules: [MakeTheMostSchedule]) {
        let activeSchedules = schedules.filter { isScheduleActiveNow($0) }
        guard !activeSchedules.isEmpty else {
            managedStore.shield.applications = nil
            managedStore.shield.applicationCategories = nil
            managedStore.shield.webDomains = nil
            managedStore.shield.webDomainCategories = nil
            managedStore.webContent.blockedByFilter = nil
            return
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
        let globalShortcutsOn = storage.isShortcutsAutoSwapEnabled
        
        for sched in activeSchedules {
            let skipAppShieldForShortcuts = (sched.defaultAction == .directAppSwap) && (sched.usesShortcutsAutoSwap || globalShortcutsOn)
            if let data = sched.selectionTokenData,
               let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
                decodedAny = true
                if !skipAppShieldForShortcuts {
                    mergedAppSelection.applicationTokens.formUnion(decoded.applicationTokens)
                    mergedAppSelection.categoryTokens.formUnion(decoded.categoryTokens)
                }
                mergedWebSelection.webDomainTokens.formUnion(decoded.webDomainTokens)
                mergedWebSelection.categoryTokens.formUnion(decoded.categoryTokens)
            }
        }
        
        let allSkipAppShield = activeSchedules.allSatisfy {
            ($0.defaultAction == .directAppSwap) && ($0.usesShortcutsAutoSwap || globalShortcutsOn)
        }
        
        if decodedAny {
            managedStore.shield.applications = mergedAppSelection.applicationTokens.isEmpty ? nil : mergedAppSelection.applicationTokens
            if mergedAppSelection.categoryTokens.isEmpty {
                managedStore.shield.applicationCategories = nil
            } else {
                managedStore.shield.applicationCategories = .specific(mergedAppSelection.categoryTokens)
            }
            if mergedWebSelection.categoryTokens.isEmpty {
                managedStore.shield.webDomainCategories = nil
            } else {
                managedStore.shield.webDomainCategories = .specific(mergedWebSelection.categoryTokens)
            }
            managedStore.shield.webDomains = mergedWebSelection.webDomainTokens.isEmpty ? nil : mergedWebSelection.webDomainTokens
        } else if let selection = storage.loadFamilyActivitySelection() {
            if allSkipAppShield {
                managedStore.shield.applications = nil
                managedStore.shield.applicationCategories = nil
            } else {
                managedStore.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
                if selection.categoryTokens.isEmpty {
                    managedStore.shield.applicationCategories = nil
                } else {
                    managedStore.shield.applicationCategories = .specific(selection.categoryTokens)
                }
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
    
    private func isScheduleActiveNow(_ schedule: MakeTheMostSchedule) -> Bool {
        guard schedule.isEnabled else { return false }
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
