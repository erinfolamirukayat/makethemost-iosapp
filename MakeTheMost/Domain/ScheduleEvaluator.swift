import Foundation
import FamilyControls

public struct InterceptionDecision: Equatable {
    public let shouldShield: Bool
    public let matchedSchedule: MakeTheMostSchedule?
    public let inRewardWindow: Bool
    public let remainingRewardSeconds: Int
    public let isSchedulePaused: Bool
    public let remainingPauseSeconds: Int
    
    public init(
        shouldShield: Bool,
        matchedSchedule: MakeTheMostSchedule? = nil,
        inRewardWindow: Bool = false,
        remainingRewardSeconds: Int = 0,
        isSchedulePaused: Bool = false,
        remainingPauseSeconds: Int = 0
    ) {
        self.shouldShield = shouldShield
        self.matchedSchedule = matchedSchedule
        self.inRewardWindow = inRewardWindow
        self.remainingRewardSeconds = remainingRewardSeconds
        self.isSchedulePaused = isSchedulePaused
        self.remainingPauseSeconds = remainingPauseSeconds
    }
}

public enum ScheduleEvaluator {
    public static let allowedSchedulePauseMinutes: Set<Int> = [3, 5]
    public static let schedulePauseCooldownMs: Int64 = 60 * 60 * 1000
    
    // MARK: - Hourly 3–5 Minute Quick Pause (Upgrade 6)
    
    public static func createSchedulePauseState(
        existingState: SchedulePauseState?,
        durationMinutes: Int,
        nowMs: Int64
    ) -> SchedulePauseState? {
        guard allowedSchedulePauseMinutes.contains(durationMinutes) else { return nil }
        if let existing = existingState, !existing.canPauseNow(nowMs: nowMs) {
            return nil
        }
        return SchedulePauseState(
            pausedUntilMs: nowMs + Int64(durationMinutes) * 60_000,
            nextPauseAvailableAtMs: nowMs + schedulePauseCooldownMs
        )
    }
    
    public static func resumeSchedulePauseEarly(
        existingState: SchedulePauseState?,
        nowMs: Int64
    ) -> SchedulePauseState? {
        guard var current = existingState else { return nil }
        current.pausedUntilMs = min(current.pausedUntilMs, nowMs)
        return current
    }
    
    // MARK: - Smart Strictness (Choice B — Upgrade 5)
    
    /// Returns `true` ONLY if `candidate` keeps 100% of `activeOriginal`'s current protections intact:
    /// - remains enabled
    /// - keeps every blocked target identifier and every opaque iOS FamilyActivitySelection token
    /// - keeps every active day of week
    /// - covers every minute `0..<1440` covered by `activeOriginal`
    /// - keeps the same `challengeCategory` and has `>= challengeDifficulty`
    public static func isScheduleEditStrictlyStricterOrEqual(
        activeOriginal: MakeTheMostSchedule,
        candidate: MakeTheMostSchedule
    ) -> Bool {
        guard candidate.isEnabled else { return false }
        
        let origTargets = Set(activeOriginal.targetConfigs.map { $0.identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        let candTargets = Set(candidate.targetConfigs.map { $0.identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        guard origTargets.isSubset(of: candTargets) else { return false }
        
        // Also compare opaque iOS FamilyActivitySelection tokens if present on activeOriginal
        if let origData = activeOriginal.selectionTokenData,
           let origSel = try? JSONDecoder().decode(FamilyActivitySelection.self, from: origData) {
            let hasOrigTokens = !origSel.applicationTokens.isEmpty ||
                !origSel.categoryTokens.isEmpty ||
                !origSel.webDomainTokens.isEmpty
            if hasOrigTokens {
                guard let candData = candidate.selectionTokenData,
                      let candSel = try? JSONDecoder().decode(FamilyActivitySelection.self, from: candData) else {
                    return false
                }
                guard origSel.applicationTokens.isSubset(of: candSel.applicationTokens),
                      origSel.categoryTokens.isSubset(of: candSel.categoryTokens),
                      origSel.webDomainTokens.isSubset(of: candSel.webDomainTokens) else {
                    return false
                }
            }
        }
        
        let origDays = Set(activeOriginal.activeDaysOfWeek)
        let candDays = Set(candidate.activeDaysOfWeek)
        guard origDays.isSubset(of: candDays) else { return false }
        
        func isMinuteCovered(startMins: Int, endMins: Int, minute: Int) -> Bool {
            if startMins == endMins { return false }
            if startMins < endMins {
                return minute >= startMins && minute < endMins
            } else {
                return minute >= startMins || minute < endMins
            }
        }
        
        for m in 0..<1440 {
            if isMinuteCovered(startMins: activeOriginal.startTimeMinutes, endMins: activeOriginal.endTimeMinutes, minute: m) &&
                !isMinuteCovered(startMins: candidate.startTimeMinutes, endMins: candidate.endTimeMinutes, minute: m) {
                return false
            }
        }
        
        guard candidate.challengeCategory == activeOriginal.challengeCategory else { return false }
        guard candidate.challengeDifficulty.ordinal >= activeOriginal.challengeDifficulty.ordinal else { return false }
        
        return true
    }
    
    /// Computes the exact epoch timestamp (ms) when the currently running active window finishes:
    /// - Daytime schedule (e.g., 9:00 AM – 5:00 PM edited at 2:00 PM) -> 5:00 PM today.
    /// - Overnight schedule (e.g., 9:30 PM – 6:30 AM edited at 10:30 PM) -> 6:30 AM tomorrow.
    public static func calculateNextWindowEndEffectiveTimestampMs(
        schedule: MakeTheMostSchedule,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int64 {
        let startOfToday = calendar.startOfDay(for: now)
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now.addingTimeInterval(86_400)
        let startOfTomorrowMs = Int64(startOfTomorrow.timeIntervalSince1970 * 1000)
        
        if schedule.endTimeMinutes >= 24 * 60 {
            return startOfTomorrowMs
        }
        
        let endHour = (schedule.endTimeMinutes / 60) % 24
        let endMin = schedule.endTimeMinutes % 60
        let nowMins = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        
        if schedule.startTimeMinutes <= schedule.endTimeMinutes {
            if nowMins < schedule.endTimeMinutes,
               let endToday = calendar.date(bySettingHour: endHour, minute: endMin, second: 0, of: startOfToday) {
                return Int64(endToday.timeIntervalSince1970 * 1000)
            }
            return startOfTomorrowMs
        } else {
            if nowMins >= schedule.startTimeMinutes,
               let endTomorrow = calendar.date(bySettingHour: endHour, minute: endMin, second: 0, of: startOfTomorrow) {
                return Int64(endTomorrow.timeIntervalSince1970 * 1000)
            } else if let endToday = calendar.date(bySettingHour: endHour, minute: endMin, second: 0, of: startOfToday) {
                return Int64(endToday.timeIntervalSince1970 * 1000)
            }
            return startOfTomorrowMs
        }
    }
    
    public static func resolveDuePendingScheduleChanges(
        schedules: [MakeTheMostSchedule],
        nowMs: Int64
    ) -> (schedules: [MakeTheMostSchedule], didChange: Bool) {
        MakeTheMostSchedule.resolveDuePendingChanges(schedules: schedules, nowMs: nowMs)
    }
    
    // MARK: - Duration, Active Days Summary & Daytime Over-Scheduling Checks (Upgrade 4)
    
    public static func calculateScheduleDurationMinutes(startTimeMinutes: Int, endTimeMinutes: Int) -> Int {
        if startTimeMinutes == endTimeMinutes { return 0 }
        if endTimeMinutes > startTimeMinutes {
            return endTimeMinutes - startTimeMinutes
        } else {
            return (24 * 60 - startTimeMinutes) + endTimeMinutes
        }
    }
    
    public static func formatScheduleDurationLabel(durationMinutes: Int) -> String {
        let clamped = max(0, durationMinutes)
        let hours = clamped / 60
        let mins = clamped % 60
        if hours > 0 && mins > 0 {
            return "\(hours)h \(mins)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(mins)m"
        }
    }
    
    /// Formats Swift Calendar weekdays (`1 = Sun, 2 = Mon .. 7 = Sat`) into Monday-first human summary.
    public static func formatActiveDaysSummary(activeDaysOfWeek: [Int]) -> String {
        let valid = Set(activeDaysOfWeek.filter { (1...7).contains($0) })
        if valid == Set(1...7) {
            return "Every day"
        }
        if valid == Set([2, 3, 4, 5, 6]) {
            return "Weekdays"
        }
        if valid == Set([1, 7]) {
            return "Weekends"
        }
        let mondayFirstOrder: [(weekday: Int, label: String)] = [
            (2, "Mon"), (3, "Tue"), (4, "Wed"), (5, "Thu"), (6, "Fri"), (7, "Sat"), (1, "Sun")
        ]
        let names = mondayFirstOrder.filter { valid.contains($0.weekday) }.map(\.label)
        return names.isEmpty ? "No days" : names.joined(separator: ", ")
    }
    
    /// Computes minutes falling within daytime waking hours (`6:00 AM` [360] – `10:00 PM` [1320]).
    public static func calculateDaytimeScheduleMinutes(startTimeMinutes: Int, endTimeMinutes: Int) -> Int {
        if startTimeMinutes == endTimeMinutes { return 0 }
        let dayStart = 6 * 60   // 360
        let dayEnd = 22 * 60    // 1320
        func overlap(_ aStart: Int, _ aEnd: Int) -> Int {
            max(0, min(aEnd, dayEnd) - max(aStart, dayStart))
        }
        if endTimeMinutes > startTimeMinutes {
            return overlap(startTimeMinutes, endTimeMinutes)
        } else {
            return overlap(startTimeMinutes, 24 * 60) + overlap(0, endTimeMinutes)
        }
    }
    
    public static func isLongDaytimeSchedule(startTimeMinutes: Int, endTimeMinutes: Int) -> Bool {
        calculateDaytimeScheduleMinutes(startTimeMinutes: startTimeMinutes, endTimeMinutes: endTimeMinutes) >= 600
    }
    
    public static func shouldWarnAboutOverScheduling(
        startTimeMinutes: Int,
        endTimeMinutes: Int,
        activeDaysCount: Int,
        selectedTargetsCount: Int
    ) -> Bool {
        guard activeDaysCount > 0 else { return false }
        let daytimeMins = calculateDaytimeScheduleMinutes(startTimeMinutes: startTimeMinutes, endTimeMinutes: endTimeMinutes)
        if daytimeMins >= 600 { return true }
        if daytimeMins >= 480 && activeDaysCount >= 7 && selectedTargetsCount >= 6 { return true }
        return false
    }
    
    // MARK: - Active Schedule & Interception Evaluation
    
    public static func isScheduleCurrentlyActive(
        schedule: MakeTheMostSchedule,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        guard schedule.isEnabled else { return false }
        
        let dayOfWeek = calendar.component(.weekday, from: now) // 1 = Sunday ... 7 = Saturday
        guard schedule.activeDaysOfWeek.contains(dayOfWeek) else { return false }
        
        let hour = calendar.component(.hour, from: now)
        let minute = calendar.component(.minute, from: now)
        let currentMinutesFromMidnight = hour * 60 + minute
        
        if schedule.startTimeMinutes <= schedule.endTimeMinutes {
            return currentMinutesFromMidnight >= schedule.startTimeMinutes &&
                   currentMinutesFromMidnight < schedule.endTimeMinutes
        } else {
            return currentMinutesFromMidnight >= schedule.startTimeMinutes ||
                   currentMinutesFromMidnight < schedule.endTimeMinutes
        }
    }
    
    public static func hasAnyActiveScheduleWindow(
        schedules: [MakeTheMostSchedule],
        now: Date = Date()
    ) -> Bool {
        schedules.contains { isScheduleCurrentlyActive(schedule: $0, now: now) }
    }
    
    public static func canEditScheduleSettings(
        schedule: MakeTheMostSchedule,
        now: Date = Date()
    ) -> Bool {
        !isScheduleCurrentlyActive(schedule: schedule, now: now)
    }
    
    /// Evaluates overall interception status across all active schedules, respecting both:
    /// - 15-minute challenge bypass reward windows
    /// - 3–5 minute hourly quick pauses (`SchedulePauseState`)
    public static func evaluateCurrentInterception(
        schedules: [MakeTheMostSchedule],
        now: Date = Date(),
        storage: AppGroupStorage = .shared
    ) -> InterceptionDecision {
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)
        let activeSchedules = schedules.filter { isScheduleCurrentlyActive(schedule: $0, now: now) }
        guard let firstActive = activeSchedules.first else {
            return InterceptionDecision(
                shouldShield: false,
                matchedSchedule: nil,
                inRewardWindow: false,
                remainingRewardSeconds: 0,
                isSchedulePaused: false,
                remainingPauseSeconds: 0
            )
        }
        
        let pauseStates = storage.loadSchedulePauseStates()
        let unpausedActives = activeSchedules.filter { sched in
            guard let ps = pauseStates[sched.id] else { return true }
            return !ps.isCurrentlyPaused(nowMs: nowMs)
        }
        
        if unpausedActives.isEmpty {
            let maxPauseRem = activeSchedules.compactMap { pauseStates[$0.id]?.remainingPauseSeconds(nowMs: nowMs) }.max() ?? 0
            return InterceptionDecision(
                shouldShield: false,
                matchedSchedule: firstActive,
                inRewardWindow: false,
                remainingRewardSeconds: 0,
                isSchedulePaused: true,
                remainingPauseSeconds: maxPauseRem
            )
        }
        
        let effectiveActive = unpausedActives[0]
        let isRewarded = storage.isRewardWindowActive()
        let remainingSeconds = storage.remainingRewardSeconds()
        
        if isRewarded {
            return InterceptionDecision(
                shouldShield: false,
                matchedSchedule: effectiveActive,
                inRewardWindow: true,
                remainingRewardSeconds: remainingSeconds,
                isSchedulePaused: false,
                remainingPauseSeconds: 0
            )
        }
        
        return InterceptionDecision(
            shouldShield: true,
            matchedSchedule: effectiveActive,
            inRewardWindow: false,
            remainingRewardSeconds: 0,
            isSchedulePaused: false,
            remainingPauseSeconds: 0
        )
    }
}
