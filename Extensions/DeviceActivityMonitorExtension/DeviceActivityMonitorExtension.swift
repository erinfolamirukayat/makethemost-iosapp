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
        }
    }
    
    private func applyCurrentShields(storage: AppGroupStorage, schedules: [MakeTheMostSchedule]) {
        let activeSchedule = schedules.first { isScheduleActiveNow($0) } ?? schedules.first
        let customDomains: Set<WebDomain> = Set(
            (activeSchedule?.targetConfigs ?? [])
                .filter { $0.isUrl && !$0.identifier.isEmpty }
                .map { WebDomain(domain: $0.identifier) }
        )
        
        if let selection = storage.loadFamilyActivitySelection() {
            managedStore.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
            managedStore.shield.applicationCategories = selection.categoryTokens.isEmpty
                ? nil
                : ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)
            let mergedDomains = selection.webDomainTokens.union(customDomains)
            managedStore.shield.webDomains = mergedDomains.isEmpty ? nil : mergedDomains
        } else if !customDomains.isEmpty {
            managedStore.shield.webDomains = customDomains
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
