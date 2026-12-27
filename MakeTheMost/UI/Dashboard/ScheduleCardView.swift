import SwiftUI
import FamilyControls
import ManagedSettings

/// Compact Schedule Row & Details Modal with Anti-Tamper Lock matching Android v1.0.4 `DashboardScreen.kt`
public struct CompactScheduleRow: View {
    @Environment(\.mtmPalette) private var palette
    public let schedule: MakeTheMostSchedule
    public let isLocked: Bool
    public let onClick: () -> Void
    public let onEdit: () -> Void
    public let onDelete: () -> Void
    
    private var timeWindowFormatted: String {
        "\(Theme.formatMinutes(schedule.startTimeMinutes)) – \(Theme.formatMinutes(schedule.endTimeMinutes))"
    }
    
    public var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(schedule.name)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                    .lineLimit(1)
                
                Text("\(timeWindowFormatted) • \(schedule.challengeCategory.displayName)")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(palette.textSecondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            // Anti-Tamper Lock matching Android DashboardScreen.kt 1:1:
            // - When active (`isLocked`): shows "Locked • View" amber pill and hides Delete completely
            // - When outside active window (`!isLocked`): shows "Edit" emerald pill + Delete button
            HStack(spacing: 8) {
                Button(action: {
                    if isLocked {
                        onClick()
                    } else {
                        onEdit()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: isLocked ? "lock.fill" : "pencil")
                            .font(.system(size: 11, weight: .bold))
                        Text(isLocked ? "Locked • View" : "Edit")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(isLocked ? palette.alertWarningText : palette.alertSuccessText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(isLocked ? palette.alertWarningBg : palette.alertSuccessBg)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isLocked ? palette.alertWarningBorder : palette.alertSuccessBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                
                if !isLocked {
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
    public let onEditSchedule: () -> Void
    
    @State private var now: Date = Date()
    private let ticker = Timer.publish(every: 5, on: .main, in: .common).autoconnect()
    
    private var isLocked: Bool {
        !ScheduleEvaluator.canEditScheduleSettings(schedule: schedule, now: now)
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
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(schedule.name)
                                .font(.system(size: 20, weight: .heavy))
                                .foregroundColor(palette.textPrimary)
                            Text("\(timeWindowFormatted) • Daily")
                                .font(.system(size: 13))
                                .foregroundColor(palette.textSecondary)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: isLocked ? "lock.fill" : "lock.open.fill")
                                .font(.system(size: 11))
                            Text(isLocked ? "Active Now" : "Scheduled")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(isLocked ? palette.warning : palette.primary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background((isLocked ? palette.warning : palette.primary).opacity(0.16))
                        .cornerRadius(8)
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
                    
                    // 2. Focus Hub Experiences
                    VStack(alignment: .leading, spacing: 6) {
                        Text("PURPOSEFUL FOCUS HUB")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundColor(palette.textSecondary)
                            .tracking(0.5)
                        
                        VStack(alignment: .leading, spacing: 4) {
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
                            if schedule.hubExperiences.contains(.customMotivationPrompt) {
                                Text("Prompts: \(schedule.defaultMotivationCards.joined(separator: ", "))")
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
                    
                    if isLocked {
                        Text("🔒 Settings and deletion are locked while this focus window is running (until \(Theme.formatMinutes(schedule.endTimeMinutes))) to protect your adherence.")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.alertWarningText)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(palette.alertWarningBg)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(palette.alertWarningBorder, lineWidth: 1)
                            )
                    } else {
                        Button(action: {
                            if ScheduleEvaluator.canEditScheduleSettings(schedule: schedule, now: Date()) {
                                dismiss()
                                onEditSchedule()
                            } else {
                                now = Date()
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "pencil")
                                Text("Edit Schedule")
                            }
                            .primaryButtonStyle()
                        }
                        .padding(.top, 6)
                    }
                }
                .padding(22)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Schedule Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(isLocked ? "Done" : "Close") { dismiss() }
                        .foregroundColor(palette.primary)
                }
            }
            .onAppear { now = Date() }
            .onReceive(ticker) { tick in now = tick }
        }
    }
}
