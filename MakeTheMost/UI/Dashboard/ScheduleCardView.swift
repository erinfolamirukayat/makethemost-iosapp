import SwiftUI
import FamilyControls
import ManagedSettings

/// Compact Schedule Row & Details Modal with Smart Strictness `Undo` & Hourly Quick Pause (Upgrades 4, 5, & 6).
public struct CompactScheduleRow: View {
    @Environment(\.mtmPalette) private var palette
    public let schedule: MakeTheMostSchedule
    public let isActiveNow: Bool
    public let pauseState: SchedulePauseState?
    public let nowMs: Int64
    public let onClick: () -> Void
    public let onEdit: () -> Void
    public let onDelete: () -> Void
    public let onUndoPendingChange: () -> Void
    
    public init(
        schedule: MakeTheMostSchedule,
        isActiveNow: Bool,
        pauseState: SchedulePauseState? = nil,
        nowMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        onClick: @escaping () -> Void,
        onEdit: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onUndoPendingChange: @escaping () -> Void = {}
    ) {
        self.schedule = schedule
        self.isActiveNow = isActiveNow
        self.pauseState = pauseState
        self.nowMs = nowMs
        self.onClick = onClick
        self.onEdit = onEdit
        self.onDelete = onDelete
        self.onUndoPendingChange = onUndoPendingChange
    }
    
    private var timeWindowFormatted: String {
        "\(Theme.formatMinutes(schedule.startTimeMinutes)) – \(Theme.formatMinutes(schedule.endTimeMinutes))"
    }
    
    private var activeDaysLabel: String {
        ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: schedule.activeDaysOfWeek)
    }
    
    private var isPausedNow: Bool {
        isActiveNow && (pauseState?.isCurrentlyPaused(nowMs: nowMs) == true)
    }
    
    private var remainingPauseMins: Int {
        guard let ps = pauseState else { return 0 }
        return max(1, (ps.remainingPauseSeconds(nowMs: nowMs) + 59) / 60)
    }
    
    private var pendingEffectiveTimeLabel: String {
        Theme.formatMinutes(schedule.endTimeMinutes)
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(schedule.name)
                            .font(.system(size: 16.5, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(1)
                        
                        if isPausedNow {
                            Text("Paused (\(remainingPauseMins)m)")
                                .font(.system(size: 10.5, weight: .heavy))
                                .foregroundColor(palette.alertWarningText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(palette.alertWarningBg)
                                .clipShape(Capsule())
                        } else if isActiveNow {
                            Text("Active")
                                .font(.system(size: 10.5, weight: .heavy))
                                .foregroundColor(palette.alertSuccessText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(palette.alertSuccessBg)
                                .clipShape(Capsule())
                        }
                    }
                    
                    Text("\(timeWindowFormatted) · \(activeDaysLabel)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(palette.textSecondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                HStack(spacing: 8) {
                    Button(action: onEdit) {
                        HStack(spacing: 4) {
                            Image(systemName: "pencil")
                                .font(.system(size: 11, weight: .bold))
                            Text("Edit")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(palette.alertSuccessText)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(palette.alertSuccessBg)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(palette.alertSuccessBorder, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: onDelete) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 13))
                            .foregroundColor(palette.alertErrorText)
                            .frame(width: 30, height: 30)
                            .background(palette.alertErrorBg)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(palette.alertErrorBorder, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Prominent Pending Change Pill with Inline Undo Button (Upgrade 5)
            if schedule.hasPendingChange {
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.alertWarningText)
                    
                    Text(
                        schedule.pendingDelete
                            ? "Deleting at \(pendingEffectiveTimeLabel)"
                            : "Updates at \(pendingEffectiveTimeLabel)"
                    )
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(palette.alertWarningText)
                    
                    Spacer()
                    
                    Button(action: onUndoPendingChange) {
                        Text("Undo")
                            .font(.system(size: 11.5, weight: .heavy))
                            .foregroundColor(palette.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(palette.card)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.alertWarningBorder, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(palette.alertWarningBg)
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(palette.alertWarningBorder, lineWidth: 1)
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(palette.surface)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(palette.border, lineWidth: 1)
        )
        .shadow(color: palette.isDark ? .clear : Color.black.opacity(0.05), radius: 3, x: 0, y: 2)
        .contentShape(Rectangle())
        .onTapGesture {
            onClick()
        }
    }
}

public struct ScheduleDetailsModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    public let schedule: MakeTheMostSchedule
    public let pauseState: SchedulePauseState?
    public let onEditSchedule: () -> Void
    public let onUndoPendingChange: () -> Void
    public let onQuickPause: (Int) -> Void
    public let onResumePauseEarly: () -> Void
    
    @State private var now: Date = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    public init(
        schedule: MakeTheMostSchedule,
        pauseState: SchedulePauseState? = nil,
        onEditSchedule: @escaping () -> Void,
        onUndoPendingChange: @escaping () -> Void = {},
        onQuickPause: @escaping (Int) -> Void = { _ in },
        onResumePauseEarly: @escaping () -> Void = {}
    ) {
        self.schedule = schedule
        self.pauseState = pauseState
        self.onEditSchedule = onEditSchedule
        self.onUndoPendingChange = onUndoPendingChange
        self.onQuickPause = onQuickPause
        self.onResumePauseEarly = onResumePauseEarly
    }
    
    private var nowMs: Int64 {
        Int64(now.timeIntervalSince1970 * 1000)
    }
    
    private var isActiveNow: Bool {
        ScheduleEvaluator.isScheduleCurrentlyActive(schedule: schedule, now: now)
    }
    
    private var decodedNativeSelection: FamilyActivitySelection? {
        guard let data = schedule.selectionTokenData else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }
    
    private var decodedNativeCounts: (apps: Int, categories: Int) {
        guard let sel = decodedNativeSelection else { return (0, 0) }
        return (sel.applicationTokens.count, sel.categoryTokens.count)
    }
    
    private var totalBlockedCount: Int {
        schedule.targetConfigs.count + decodedNativeCounts.apps + decodedNativeCounts.categories
    }
    
    private var timeWindowFormatted: String {
        "\(Theme.formatMinutes(schedule.startTimeMinutes)) – \(Theme.formatMinutes(schedule.endTimeMinutes))"
    }
    
    private var activeDaysLabel: String {
        ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: schedule.activeDaysOfWeek)
    }
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Prominent Pending Change Banner at Top of Details Sheet (Upgrade 5)
                    if schedule.hasPendingChange {
                        HStack(spacing: 10) {
                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundColor(palette.alertWarningText)
                            Text(
                                schedule.pendingDelete
                                    ? "Deleting at \(Theme.formatMinutes(schedule.endTimeMinutes))"
                                    : "Updates at \(Theme.formatMinutes(schedule.endTimeMinutes))"
                            )
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.alertWarningText)
                            
                            Spacer()
                            
                            Button("Undo") {
                                onUndoPendingChange()
                            }
                            .font(.system(size: 12.5, weight: .heavy))
                            .foregroundColor(palette.textPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(palette.card)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.alertWarningBorder, lineWidth: 1)
                            )
                        }
                        .padding(12)
                        .background(palette.alertWarningBg)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(palette.alertWarningBorder, lineWidth: 1)
                        )
                    }
                    
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(schedule.name)
                                .font(.system(size: 20, weight: .heavy))
                                .foregroundColor(palette.textPrimary)
                            Text("\(timeWindowFormatted) • \(activeDaysLabel)")
                                .font(.system(size: 13))
                                .foregroundColor(palette.textSecondary)
                        }
                        Spacer()
                        let isPaused = isActiveNow && (pauseState?.isCurrentlyPaused(nowMs: nowMs) == true)
                        HStack(spacing: 4) {
                            Image(systemName: isPaused ? "pause.circle.fill" : (isActiveNow ? "lock.fill" : "calendar"))
                                .font(.system(size: 11))
                            Text(isPaused ? "Paused" : (isActiveNow ? "Active" : activeDaysLabel))
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(isPaused ? palette.warning : palette.primary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background((isPaused ? palette.warning : palette.primary).opacity(0.16))
                        .cornerRadius(8)
                    }
                    
                    // Hourly 3–5 Minute Quick Pause Card when Schedule is Active (Upgrade 6)
                    if isActiveNow {
                        quickPauseSection
                    }
                    
                    // 1. Blocked Items
                    VStack(alignment: .leading, spacing: 8) {
                        Text("BLOCKED APPS & WEBSITES (\(totalBlockedCount))")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundColor(palette.primary)
                            .tracking(0.5)
                        
                        if let sel = decodedNativeSelection,
                           (!sel.applicationTokens.isEmpty || !sel.categoryTokens.isEmpty) {
                            ForEach(Array(sel.applicationTokens), id: \.self) { appToken in
                                HStack {
                                    Label(appToken)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundColor(palette.textPrimary)
                                    Spacer()
                                    Text("App")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(palette.alertSuccessText)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(palette.alertSuccessBg)
                                        .cornerRadius(6)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(palette.chipBackground)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(palette.chipBorder, lineWidth: 1)
                                )
                            }
                            
                            ForEach(Array(sel.categoryTokens), id: \.self) { catToken in
                                HStack {
                                    Label(catToken)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundColor(palette.textPrimary)
                                    Spacer()
                                    Text("Category")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(palette.alertWarningText)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(palette.alertWarningBg)
                                        .cornerRadius(6)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(palette.chipBackground)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(palette.chipBorder, lineWidth: 1)
                                )
                            }
                        }
                        
                        if schedule.targetConfigs.isEmpty && (decodedNativeCounts.apps + decodedNativeCounts.categories == 0) {
                            Text("No specific apps or websites selected.")
                                .font(.system(size: 13))
                                .foregroundColor(palette.textSecondary)
                        } else {
                            ForEach(schedule.targetConfigs) { target in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(PresetCatalog.cleanAppLabel(target.displayName))
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundColor(palette.textPrimary)
                                        Text(target.isUrl ? "Website • \(target.identifier)" : "App")
                                            .font(.system(size: 11))
                                            .foregroundColor(palette.textSecondary)
                                    }
                                    Spacer()
                                    Text(target.isUrl ? "Web" : "App")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(target.isUrl ? palette.chipText : palette.alertSuccessText)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(target.isUrl ? palette.chipBorder : palette.alertSuccessBg)
                                        .cornerRadius(6)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(palette.chipBackground)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(palette.chipBorder, lineWidth: 1)
                                )
                            }
                        }
                    }
                    
                    // 2. Purposeful Alternative
                    VStack(alignment: .leading, spacing: 6) {
                        Text("PURPOSEFUL ALTERNATIVE")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundColor(palette.textSecondary)
                            .tracking(0.5)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            if schedule.defaultAction == .motivationCard {
                                Text("🧘 Motivation Card")
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                                Text("Prompts: \(schedule.defaultMotivationCards.joined(separator: ", "))")
                                    .font(.system(size: 12))
                                    .foregroundColor(palette.textSecondary)
                            } else {
                                let experiencesSummary = schedule.hubExperiences
                                    .map { "\($0.emoji) \($0.shortTitle)" }
                                    .joined(separator: " • ")
                                Text(experiencesSummary)
                                    .font(.system(size: 13.5, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                                
                                if schedule.hubExperiences.contains(.languageSpark) {
                                    Text("Language: \(schedule.languageSparkLanguage.flagEmoji) \(schedule.languageSparkLanguage.displayName)")
                                        .font(.system(size: 12))
                                        .foregroundColor(palette.textSecondary)
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.chipBackground)
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(palette.chipBorder, lineWidth: 1)
                        )
                    }
                    
                    // 3. Bypass Challenge
                    VStack(alignment: .leading, spacing: 6) {
                        Text("BYPASS CHALLENGE")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundColor(palette.textSecondary)
                            .tracking(0.5)
                        
                        HStack(spacing: 8) {
                            Image(systemName: "bolt.fill")
                                .foregroundColor(palette.warning)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(schedule.challengeCategory.displayName)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                                Text("\(schedule.challengeDifficulty.displayName) (\(schedule.challengeDifficulty.multiplierLabel)) • 15-minute temporary unlock")
                                    .font(.system(size: 12))
                                    .foregroundColor(palette.textSecondary)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.chipBackground)
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(palette.chipBorder, lineWidth: 1)
                        )
                    }
                    
                    Button(action: {
                        dismiss()
                        onEditSchedule()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "pencil")
                            Text("Edit Schedule")
                        }
                        .primaryButtonStyle()
                    }
                    .padding(.top, 6)
                }
                .padding(22)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Schedule Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(palette.primary)
                }
            }
            .onAppear { now = Date() }
            .onReceive(ticker) { tick in now = tick }
        }
    }
    
    @ViewBuilder
    private var quickPauseSection: some View {
        let canPause = (pauseState == nil) || (pauseState?.canPauseNow(nowMs: nowMs) == true)
        let isPaused = (pauseState?.isCurrentlyPaused(nowMs: nowMs) == true)
        
        VStack(alignment: .leading, spacing: 8) {
            Text("QUICK PAUSE (ONCE PER HOUR)")
                .font(.system(size: 11, weight: .heavy))
                .foregroundColor(palette.primary)
                .tracking(0.5)
            
            if isPaused, let ps = pauseState {
                let remSec = ps.remainingPauseSeconds(nowMs: nowMs)
                let mins = remSec / 60
                let secs = remSec % 60
                HStack {
                    Text(String(format: "Paused • %d:%02d remaining", mins, secs))
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(palette.warning)
                    Spacer()
                    Button(action: onResumePauseEarly) {
                        Text("Resume Early")
                            .font(.system(size: 12.5, weight: .heavy))
                            .foregroundColor(palette.buttonOnPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(palette.primary)
                            .cornerRadius(9)
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
                .background(palette.alertWarningBg)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.alertWarningBorder, lineWidth: 1)
                )
            } else if canPause {
                HStack(spacing: 10) {
                    Button(action: { onQuickPause(3) }) {
                        Text("Pause 3 min")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundColor(palette.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(palette.alertSuccessBg)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.primary, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: { onQuickPause(5) }) {
                        Text("Pause 5 min")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundColor(palette.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(palette.alertSuccessBg)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.primary, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            } else if let ps = pauseState {
                Text("3–5 min pause available in \(ps.remainingCooldownMinutes(nowMs: nowMs))m")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(palette.textMuted)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.chipBackground)
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(palette.chipBorder, lineWidth: 1)
                    )
            }
        }
    }
}
