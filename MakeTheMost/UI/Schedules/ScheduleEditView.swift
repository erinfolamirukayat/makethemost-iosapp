import SwiftUI
import UIKit
import FamilyControls
import ManagedSettings

/// Checks whether a replacement app URL scheme is installed on the current device.
/// On Simulator (where App Store apps are not installed), returns `true` so the catalog remains testable.
fileprivate func isReplacementSchemeInstalledOnDevice(_ scheme: String) -> Bool {
    #if targetEnvironment(simulator)
    return true
    #else
    guard let url = URL(string: scheme) else { return false }
    return UIApplication.shared.canOpenURL(url)
    #endif
}

/// Schedule Creation & Editing Screen (Android v1.0.9 / v25 Parity — Upgrades 2, 3, 4, 5, & 8):
/// - **New Schedule (`existingSchedule == nil`):** Clean **4-Step Wizard** (`Step 1 of 4` .. `Step 4 of 4`):
///   1. Stacked Apps & Websites + 1-Tap `"Close browser loophole too?"` companion domain banner + `120`-char URL cap.
///   2. Neutral Radio-Button Purposeful Alternative (`Focus Hub & App Swap` `— OR —` `Motivation Card` with `60`-char live counter).
///   3. 15-Minute Bypass Challenge + inline `Step3MemoryVersePromptTag` (hiding Difficulty when custom memory verse is active).
///   4. 2-Column Focus Window Presets (`Custom` collapse), Monday-first 7 Day-of-Week pills, and Daytime Over-Scheduling heads-up.
/// - **Edit Schedule (`existingSchedule != nil`):** Single-page **4 Collapsible Summary Cards** with Choice B **Smart Strictness**
///   (stricter/equal edits save immediately; relaxing edits during an active window stage for window end `"Schedule for <End Time>"`).
public struct RuleSetupView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    public let existingSchedule: MakeTheMostSchedule?
    public let existingSchedules: [MakeTheMostSchedule]
    public let availableMotivationCards: [String]
    public let onAddCustomMotivationCard: (String) -> Void
    public let onSaveSchedule: (MakeTheMostSchedule) -> Void
    public let onDeleteSchedule: ((String) -> Void)?
    public let onCancel: () -> Void
    
    private static let totalWizardSteps: Int = 4
    private static let mondayFirstDayPills: [(weekday: Int, shortLabel: String)] = [
        (2, "M"),
        (3, "T"),
        (4, "W"),
        (5, "T"),
        (6, "F"),
        (7, "S"),
        (1, "S")
    ]
    
    private enum EditCollapsibleSection: String, Equatable {
        case hoursAndDays
        case blockedTargets
        case alternative
        case challenge
    }
    
    private enum ActiveTimePickerType: Identifiable {
        case start
        case end
        var id: String { self == .start ? "start" : "end" }
    }
    
    @State private var currentStep: Int = 1
    @State private var expandedEditSection: EditCollapsibleSection? = nil
    
    // Step 1: Per-Schedule Isolated FamilyActivitySelection + Websites
    @State private var localActivitySelection: FamilyActivitySelection
    @State private var selectedTargets: [InterceptionTargetConfig]
    
    // Step 2: Neutral Radio-Button Purposeful Alternative (nil initially on brand-new schedule!)
    @State private var selectedAction: InterceptionAction?
    @State private var selectedHubExperiences: [HubExperienceType]
    @State private var selectedSparkLanguage: LanguageSparkLanguage
    @State private var defaultReplacementApps: [PresetCatalog.ReplacementAppOption]
    @State private var defaultSelectedCards: [String]
    
    // Step 3: 15-Minute Bypass Challenge
    @State private var challengeCategory: ChallengeCategory?
    @State private var challengeDifficulty: ChallengeDifficulty
    
    // Step 4: Focus Window Presets, Custom Time Pickers, & Active Days of Week
    @State private var ruleName: String
    @State private var startTimeMinutes: Int
    @State private var endTimeMinutes: Int
    @State private var activeDaysOfWeek: Set<Int>
    @State private var selectedPresetId: String?
    @State private var isCustomHoursMode: Bool
    
    // Modals, Alerts, & Sheets
    @State private var showFamilyPickerSheet: Bool = false
    @State private var showAppSearchSheet: Bool = false
    @State private var showAddCustomUrlSheet: Bool = false
    @State private var showReplacementSearchSheet: Bool = false
    @State private var showAddCustomCardSheet: Bool = false
    @State private var showOverSchedulingAlert: Bool = false
    @State private var showDeleteConfirmAlert: Bool = false
    @State private var editingTimePicker: ActiveTimePickerType? = nil
    
    public init(
        existingSchedule: MakeTheMostSchedule?,
        existingSchedules: [MakeTheMostSchedule] = [],
        availableMotivationCards: [String],
        onAddCustomMotivationCard: @escaping (String) -> Void,
        onSaveSchedule: @escaping (MakeTheMostSchedule) -> Void,
        onDeleteSchedule: ((String) -> Void)? = nil,
        onCancel: @escaping () -> Void
    ) {
        self.existingSchedule = existingSchedule
        self.existingSchedules = existingSchedules
        self.availableMotivationCards = availableMotivationCards
        self.onAddCustomMotivationCard = onAddCustomMotivationCard
        self.onSaveSchedule = onSaveSchedule
        self.onDeleteSchedule = onDeleteSchedule
        self.onCancel = onCancel
        
        if let existing = existingSchedule {
            // Seed from staged pendingNextDaySchedule if one exists so re-opening shows latest pending edits!
            let seed = existing.pendingNextDaySchedule ?? existing
            _selectedTargets = State(initialValue: seed.targetConfigs)
            
            if let tokenData = seed.selectionTokenData,
               let decodedSelection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: tokenData) {
                _localActivitySelection = State(initialValue: decodedSelection)
            } else {
                _localActivitySelection = State(initialValue: FamilyActivitySelection())
            }
            
            let rawSchemes = (seed.defaultReplacementPackage ?? "")
                .split(separator: "|")
                .map { PresetCatalog.iosUrlScheme(for: String($0).trimmingCharacters(in: .whitespaces)) }
                .filter { !$0.isEmpty }
            let rawLabels = (seed.defaultReplacementLabel ?? "")
                .split(separator: "|")
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            let pairs = rawSchemes.enumerated().map { idx, scheme in
                let lbl = idx < rawLabels.count ? rawLabels[idx] : "YouVersion Bible"
                return PresetCatalog.ReplacementAppOption(scheme: scheme, label: lbl)
            }
            
            let isMotivationOnly = (seed.defaultAction == .motivationCard) ||
                (seed.hubExperiences == [.customMotivationPrompt])
            _selectedAction = State(initialValue: isMotivationOnly ? .motivationCard : .productivityHub)
            
            let nonPromptSpaces = seed.hubExperiences.filter { $0 != .customMotivationPrompt }
            _selectedHubExperiences = State(initialValue: Array(nonPromptSpaces.prefix(3)))
            _selectedSparkLanguage = State(initialValue: seed.languageSparkLanguage)
            _defaultReplacementApps = State(initialValue: Array(pairs.prefix(3)))
            _defaultSelectedCards = State(initialValue: Array(seed.defaultMotivationCards.prefix(3)))
            _challengeCategory = State(initialValue: seed.challengeCategory)
            _challengeDifficulty = State(initialValue: seed.challengeDifficulty)
            _ruleName = State(initialValue: seed.name)
            _startTimeMinutes = State(initialValue: seed.startTimeMinutes)
            _endTimeMinutes = State(initialValue: seed.endTimeMinutes)
            _activeDaysOfWeek = State(initialValue: seed.activeDaysOfWeek.isEmpty ? Set(1...7) : Set(seed.activeDaysOfWeek))
            
            let matchedPreset = PresetCatalog.focusWindowPresets.first(where: {
                $0.startTimeMinutes == seed.startTimeMinutes && $0.endTimeMinutes == seed.endTimeMinutes
            })
            _selectedPresetId = State(initialValue: matchedPreset?.id)
            _isCustomHoursMode = State(initialValue: matchedPreset == nil)
        } else {
            // Brand-new schedule: neutral defaults (0 apps, nil alternative radio choice, nil challenge category)
            let defaultPreset = PresetCatalog.focusWindowPresets[0]
            _localActivitySelection = State(initialValue: FamilyActivitySelection())
            _selectedTargets = State(initialValue: [])
            _selectedAction = State(initialValue: nil)
            _selectedHubExperiences = State(initialValue: [])
            _selectedSparkLanguage = State(initialValue: AppGroupStorage.shared.preferredLanguageSpark)
            _defaultReplacementApps = State(initialValue: [])
            _defaultSelectedCards = State(initialValue: [])
            _challengeCategory = State(initialValue: nil)
            _challengeDifficulty = State(initialValue: .easy)
            _ruleName = State(initialValue: PresetCatalog.resolveUniqueScheduleName(
                proposedName: defaultPreset.title,
                existingSchedules: existingSchedules
            ))
            _startTimeMinutes = State(initialValue: defaultPreset.startTimeMinutes)
            _endTimeMinutes = State(initialValue: defaultPreset.endTimeMinutes)
            _activeDaysOfWeek = State(initialValue: [1, 2, 3, 4, 5, 6, 7])
            _selectedPresetId = State(initialValue: defaultPreset.id)
            _isCustomHoursMode = State(initialValue: false)
        }
    }
    
    // MARK: - Computed Validation & Smart Strictness State
    
    private var familyPickerTokenCount: Int {
        localActivitySelection.applicationTokens.count +
        localActivitySelection.categoryTokens.count +
        localActivitySelection.webDomainTokens.count
    }
    
    private var totalSelectedAppsAndWebsites: Int {
        selectedTargets.count + familyPickerTokenCount
    }
    
    private var isCustomMemoryVerseHidingDifficulty: Bool {
        challengeCategory == .faithScripture && appState.memoryScriptureSettings.isUsingActiveCustomVerse
    }
    
    private var isStep2AlternativeValid: Bool {
        guard let action = selectedAction else { return false }
        switch action {
        case .productivityHub, .directAppSwap:
            return !selectedHubExperiences.isEmpty
        case .motivationCard:
            return !defaultSelectedCards.isEmpty
        }
    }
    
    private var isStep4HoursValid: Bool {
        !ruleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        startTimeMinutes != endTimeMinutes &&
        !activeDaysOfWeek.isEmpty
    }
    
    private var isEntireFormValid: Bool {
        totalSelectedAppsAndWebsites > 0 &&
        isStep2AlternativeValid &&
        challengeCategory != nil &&
        isStep4HoursValid
    }
    
    private var isWizardNextEnabled: Bool {
        switch currentStep {
        case 1:
            return totalSelectedAppsAndWebsites > 0
        case 2:
            return isStep2AlternativeValid
        case 3:
            return challengeCategory != nil
        case 4:
            return isStep4HoursValid
        default:
            return false
        }
    }
    
    private var wizardPrimaryButtonTitle: String {
        switch currentStep {
        case 1:
            return totalSelectedAppsAndWebsites == 0 ? "Select ≥ 1 App or Website" : "Next Step"
        case 2:
            guard let action = selectedAction else { return "Choose 1 Alternative Option" }
            if action == .motivationCard {
                return defaultSelectedCards.isEmpty ? "Select ≥ 1 motivation card" : "Next Step"
            } else {
                return selectedHubExperiences.isEmpty ? "Select ≥ 1 Focus Hub space" : "Next Step"
            }
        case 3:
            return challengeCategory == nil ? "Select Challenge Category" : "Next Step"
        default:
            if activeDaysOfWeek.isEmpty {
                return "Select ≥ 1 Active Day"
            }
            return "Save Schedule"
        }
    }
    
    private var isExistingScheduleActiveNow: Bool {
        guard let existing = existingSchedule else { return false }
        return ScheduleEvaluator.isScheduleCurrentlyActive(schedule: existing)
    }
    
    private var willStageEditForWindowEnd: Bool {
        guard let existing = existingSchedule, isExistingScheduleActiveNow else { return false }
        let candidate = buildCandidateSchedule()
        return !ScheduleEvaluator.isScheduleEditStrictlyStricterOrEqual(
            activeOriginal: existing,
            candidate: candidate
        )
    }
    
    private var editPrimaryButtonTitle: String {
        guard let existing = existingSchedule else { return "Save Changes" }
        if willStageEditForWindowEnd {
            return "Schedule for \(Theme.formatMinutes(existing.endTimeMinutes))"
        }
        return "Save Changes"
    }
    
    // MARK: - Body
    
    public var body: some View {
        Group {
            if let existing = existingSchedule {
                singlePageEditScheduleBody(existing: existing)
            } else {
                fourStepWizardBody
            }
        }
        .background(palette.background.ignoresSafeArea())
        .sheet(isPresented: $showFamilyPickerSheet) {
            FamilyActivityPickerSheet(selection: $localActivitySelection)
        }
        .sheet(isPresented: $showAppSearchSheet) {
            AppSearchModal(
                selectedTargets: $selectedTargets,
                onToggleTarget: toggleTarget
            )
        }
        .sheet(isPresented: $showAddCustomUrlSheet) {
            AddCustomUrlModal { domain in
                if !selectedTargets.contains(where: { $0.identifier == domain }) {
                    selectedTargets.append(
                        InterceptionTargetConfig(
                            identifier: domain,
                            displayName: domain,
                            isUrl: true,
                            action: .motivationCard
                        )
                    )
                }
            }
        }
        .sheet(isPresented: $showReplacementSearchSheet) {
            ReplacementAppSearchModal(
                selectedReplacementApps: $defaultReplacementApps,
                onToggle: toggleReplacementApp
            )
        }
        .sheet(isPresented: $showAddCustomCardSheet) {
            AddCustomMotivationCardModal { newCard in
                onAddCustomMotivationCard(newCard)
                if !defaultSelectedCards.contains(newCard) {
                    var updated = defaultSelectedCards + [newCard]
                    if updated.count > 3 { updated.removeFirst() }
                    defaultSelectedCards = updated
                }
            }
        }
        .sheet(item: $editingTimePicker) { pickerType in
            TimeWheelPickerModal(
                title: pickerType == .start ? "Select Start Time" : "Select End Time",
                initialMinutes: pickerType == .start ? startTimeMinutes : endTimeMinutes
            ) { newMinutes in
                if pickerType == .start {
                    startTimeMinutes = newMinutes
                } else {
                    endTimeMinutes = newMinutes
                }
                selectedPresetId = nil
                isCustomHoursMode = true
            }
        }
        .alert("Quick Heads-Up", isPresented: $showOverSchedulingAlert) {
            Button("Adjust Hours", role: .cancel) {}
            Button("Save Anyway") {
                commitScheduleSave(bypassOverScheduleCheck: true)
            }
        } message: {
            Text("Long daytime blocks (over 6–8 hours) often lead to burnout. Focused 2–4 hour windows build stronger daily momentum.")
        }
        .alert(
            isExistingScheduleActiveNow ? "Delete After Active Window?" : "Delete Schedule?",
            isPresented: $showDeleteConfirmAlert
        ) {
            if let existing = existingSchedule, let onDelete = onDeleteSchedule {
                Button(
                    isExistingScheduleActiveNow
                        ? "Delete at \(Theme.formatMinutes(existing.endTimeMinutes))"
                        : "Delete",
                    role: .destructive
                ) {
                    onDelete(existing.id)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let existing = existingSchedule {
                if isExistingScheduleActiveNow {
                    Text("\"\(existing.name)\" is currently active until \(Theme.formatMinutes(existing.endTimeMinutes)). It will stay active through \(Theme.formatMinutes(existing.endTimeMinutes)) and delete automatically right after.")
                } else {
                    Text("Are you sure you want to delete \"\(existing.name)\"?")
                }
            }
        }
    }
    
    // MARK: - New Schedule: 4-Step Paginated Wizard
    
    private var fourStepWizardBody: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("New Schedule")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                    
                    Spacer()
                    
                    Button(action: onCancel) {
                        Text("Cancel")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(palette.chipBackground)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.chipBorder, lineWidth: 1.5)
                            )
                    }
                }
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.border)
                            .frame(height: 5)
                        Capsule()
                            .fill(palette.primary)
                            .frame(
                                width: geo.size.width * (CGFloat(currentStep) / CGFloat(Self.totalWizardSteps)),
                                height: 5
                            )
                            .animation(.easeInOut(duration: 0.25), value: currentStep)
                    }
                }
                .frame(height: 5)
                
                Text("Step \(currentStep) of \(Self.totalWizardSteps)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 10)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch currentStep {
                    case 1:
                        step1CombinedAppsAndWebsitesView(showStepHeadline: true)
                    case 2:
                        step2NeutralRadioAlternativesView(showStepHeadline: true)
                    case 3:
                        step3BypassChallengeView(showStepHeadline: true)
                    default:
                        step4FocusPresetsAndHoursView(showStepHeadline: true)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            }
            
            HStack(spacing: 12) {
                if currentStep > 1 {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) { currentStep -= 1 }
                    }) {
                        Text("Back")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(palette.isDark ? palette.card : Color(hex: 0xF1F5F9))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.border, lineWidth: 1.5)
                            )
                    }
                    .frame(width: 110)
                }
                
                Button(action: handleWizardNextOrSave) {
                    Text(wizardPrimaryButtonTitle)
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(isWizardNextEnabled ? palette.buttonOnPrimary : palette.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(isWizardNextEnabled ? palette.primary : palette.border)
                        .clipShape(Capsule())
                }
                .disabled(!isWizardNextEnabled)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
    }
    
    // MARK: - Edit Schedule: Single-Page 4 Collapsible Summary Cards (Upgrade 5)
    
    private func singlePageEditScheduleBody(existing: MakeTheMostSchedule) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("Edit Schedule")
                    .font(.system(size: 19, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Spacer()
                
                HStack(spacing: 8) {
                    if onDeleteSchedule != nil {
                        Button(action: { showDeleteConfirmAlert = true }) {
                            Text("Delete")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(palette.error)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(palette.error.opacity(0.12))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(palette.error.opacity(0.35), lineWidth: 1)
                                )
                        }
                    }
                    
                    Button(action: onCancel) {
                        Text("Cancel")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(palette.chipBackground)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.chipBorder, lineWidth: 1.5)
                            )
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 10)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if isExistingScheduleActiveNow {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "shield.lefthalf.filled")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(palette.primary)
                                .padding(.top, 2)
                            Text("Active now until \(Theme.formatMinutes(existing.endTimeMinutes)). Adding blocks or raising difficulty applies immediately; relaxing hours or targets takes effect at \(Theme.formatMinutes(existing.endTimeMinutes)).")
                                .font(.system(size: 12))
                                .foregroundColor(palette.textSecondary)
                                .lineSpacing(2)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.alertSuccessBg)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(palette.alertSuccessBorder, lineWidth: 1)
                        )
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Schedule Name")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        TextField("Daily Focus", text: $ruleName)
                            .mtmOutlinedField()
                    }
                    
                    // Card 1: Hours & Active Days
                    collapsibleEditCard(
                        section: .hoursAndDays,
                        icon: "clock.fill",
                        title: "Hours & Active Days",
                        summary: "\(Theme.formatMinutes(startTimeMinutes)) – \(Theme.formatMinutes(endTimeMinutes)) · \(ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: Array(activeDaysOfWeek)))"
                    ) {
                        step4FocusPresetsAndHoursView(showStepHeadline: false, showNameField: false)
                    }
                    
                    // Card 2: Blocked Apps & Websites
                    collapsibleEditCard(
                        section: .blockedTargets,
                        icon: "hand.raised.fill",
                        title: "Blocked Apps & Websites",
                        summary: editBlockedTargetsSummary
                    ) {
                        step1CombinedAppsAndWebsitesView(showStepHeadline: false)
                    }
                    
                    // Card 3: Purposeful Alternative
                    collapsibleEditCard(
                        section: .alternative,
                        icon: "sparkles",
                        title: "Purposeful Alternative",
                        summary: editAlternativeSummary
                    ) {
                        step2NeutralRadioAlternativesView(showStepHeadline: false)
                    }
                    
                    // Card 4: Bypass Challenge
                    collapsibleEditCard(
                        section: .challenge,
                        icon: "bolt.shield.fill",
                        title: "15-Minute Bypass Challenge",
                        summary: editChallengeSummary
                    ) {
                        step3BypassChallengeView(showStepHeadline: false)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
            
            VStack(spacing: 6) {
                if willStageEditForWindowEnd {
                    Text("Relaxing changes will apply automatically when this window ends at \(Theme.formatMinutes(existing.endTimeMinutes)).")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(palette.alertWarningText)
                        .multilineTextAlignment(.center)
                }
                
                Button(action: { commitScheduleSave(bypassOverScheduleCheck: false) }) {
                    Text(editPrimaryButtonTitle)
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(isEntireFormValid ? palette.buttonOnPrimary : palette.textMuted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(isEntireFormValid ? palette.primary : palette.border)
                        .clipShape(Capsule())
                }
                .disabled(!isEntireFormValid)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
    }
    
    private func collapsibleEditCard<Content: View>(
        section: EditCollapsibleSection,
        icon: String,
        title: String,
        summary: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let isExpanded = (expandedEditSection == section)
        return VStack(alignment: .leading, spacing: 0) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    expandedEditSection = isExpanded ? nil : section
                }
            }) {
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(palette.primary)
                        .frame(width: 28, height: 28)
                        .background(palette.alertSuccessBg)
                        .clipShape(Circle())
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 14.5, weight: .heavy))
                            .foregroundColor(palette.textPrimary)
                        Text(summary)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.textMuted)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                Divider().background(palette.border.opacity(0.7))
                VStack(alignment: .leading, spacing: 14) {
                    content()
                }
                .padding(16)
            }
        }
        .background(palette.card)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isExpanded ? palette.primary : palette.border, lineWidth: isExpanded ? 1.5 : 1)
        )
    }
    
    private var editBlockedTargetsSummary: String {
        let urlCount = selectedTargets.filter { $0.isUrl }.count + localActivitySelection.webDomainTokens.count
        let appCount = selectedTargets.filter { !$0.isUrl }.count +
            localActivitySelection.applicationTokens.count +
            localActivitySelection.categoryTokens.count
        var parts: [String] = []
        if appCount > 0 { parts.append("\(appCount) \(appCount == 1 ? "app/category" : "apps/categories")") }
        if urlCount > 0 { parts.append("\(urlCount) \(urlCount == 1 ? "website" : "websites")") }
        return parts.isEmpty ? "None selected" : parts.joined(separator: " · ")
    }
    
    private var editAlternativeSummary: String {
        guard let action = selectedAction else { return "Choose alternative" }
        if action == .motivationCard {
            return "Motivation Cards (\(defaultSelectedCards.count)/3)"
        }
        let names = selectedHubExperiences.map { $0.shortTitle }.joined(separator: ", ")
        return names.isEmpty ? "Focus Hub & App Swap" : names
    }
    
    private var editChallengeSummary: String {
        guard let cat = challengeCategory else { return "Select challenge" }
        if cat == .faithScripture, let custom = appState.memoryScriptureSettings.activeVerse,
           appState.memoryScriptureSettings.source == .myMemoryScripture {
            return "\(cat.displayName) · \(custom.reference)"
        }
        return "\(cat.displayName) · \(challengeDifficulty.displayName)"
    }
    
    // MARK: - Step 1 of 4: Stacked Apps + Websites + 1-Tap Browser Loophole Suggestion (Upgrade 2)
    
    private func step1CombinedAppsAndWebsitesView(showStepHeadline: Bool) -> some View {
        let selectedApps = selectedTargets.filter { !$0.isUrl }
        let selectedUrls = selectedTargets.filter { $0.isUrl }
        let appTokenCount = localActivitySelection.applicationTokens.count
        let categoryTokenCount = localActivitySelection.categoryTokens.count
        let totalNativeSelected = appTokenCount + categoryTokenCount
        
        let combinedApps = (PresetCatalog.top10DistractingApps + selectedApps)
            .reduce(into: [InterceptionTargetConfig]()) { acc, item in
                if !acc.contains(where: { $0.identifier == item.identifier }) {
                    acc.append(item)
                }
            }
        
        let combinedUrls = (PresetCatalog.top10DistractingUrls + selectedUrls)
            .reduce(into: [InterceptionTargetConfig]()) { acc, item in
                if !acc.contains(where: { $0.identifier == item.identifier }) {
                    acc.append(item)
                }
            }
        
        // Companion browser domains from selected app identifiers (or top social web companions when opaque iOS tokens are picked)
        let explicitCompanionDomains = PresetCatalog.findUnselectedCompanionWebsites(selectedTargets: selectedTargets).map(\.identifier)
        let suggestedCompanionDomains: [String] = {
            if !explicitCompanionDomains.isEmpty {
                return explicitCompanionDomains
            }
            if totalNativeSelected > 0 {
                let selectedDomainSet = Set(selectedUrls.map { $0.identifier.lowercased() })
                let commonSocialDomains = ["instagram.com", "youtube.com", "tiktok.com", "x.com", "reddit.com", "facebook.com"]
                let missing = commonSocialDomains.filter { !selectedDomainSet.contains($0) }
                // Only show when user hasn't already picked any social websites yet so it stays crisp and non-nagging
                return selectedDomainSet.isEmpty ? missing : []
            }
            return []
        }()
        
        let simDropdownLabel = selectedApps.isEmpty
            ? "Select Distracting Apps & Games"
            : selectedApps.map { PresetCatalog.cleanAppLabel($0.displayName) }.joined(separator: ", ")
        
        let devicePickerLabel: String = {
            if totalNativeSelected == 0 {
                return "Select Distracting Apps & Games"
            }
            var parts: [String] = []
            if appTokenCount > 0 {
                parts.append("\(appTokenCount) \(appTokenCount == 1 ? "app" : "apps")")
            }
            if categoryTokenCount > 0 {
                parts.append("\(categoryTokenCount) \(categoryTokenCount == 1 ? "category" : "categories")")
            }
            return parts.joined(separator: ", ")
        }()
        
        return VStack(alignment: .leading, spacing: 16) {
            if showStepHeadline {
                Text("What distracts you most?")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("Pick the apps and browser websites you want to intercept during focus hours.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
            }
            
            // Section A: Apps on Your Device
            VStack(alignment: .leading, spacing: 10) {
                Text("APPS ON YOUR DEVICE")
                    .font(.system(size: 11.5, weight: .heavy))
                    .tracking(0.8)
                    .foregroundColor(palette.textMuted)
                
                #if targetEnvironment(simulator)
                MultiSelectDropdownBox(
                    label: simDropdownLabel,
                    badgeText: "\(selectedApps.count) selected",
                    items: combinedApps,
                    isItemSelected: { item in selectedTargets.contains(where: { $0.identifier == item.identifier }) },
                    itemLabel: { PresetCatalog.cleanAppLabel($0.displayName) },
                    onToggleItem: toggleTarget,
                    actionItemLabel: "🔍 Search more apps...",
                    onActionItemClick: { showAppSearchSheet = true }
                )
                #else
                Button(action: { showFamilyPickerSheet = true }) {
                    HStack(spacing: 8) {
                        Text(devicePickerLabel)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Text("\(totalNativeSelected) selected")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundColor(palette.isDark ? palette.primary : Color(hex: 0x065F46))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(palette.alertSuccessBg)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(palette.alertSuccessBorder, lineWidth: 1)
                            )
                        
                        Image(systemName: "chevron.down")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .background(palette.card)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(palette.border, lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
                
                if !localActivitySelection.applicationTokens.isEmpty || !localActivitySelection.categoryTokens.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(localActivitySelection.applicationTokens), id: \.self) { appToken in
                            HStack {
                                Label(appToken)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(palette.textPrimary)
                                Spacer()
                                Button(action: {
                                    localActivitySelection.applicationTokens.remove(appToken)
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(palette.textMuted)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(palette.surface)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(palette.border, lineWidth: 1)
                            )
                        }
                        
                        ForEach(Array(localActivitySelection.categoryTokens), id: \.self) { catToken in
                            HStack {
                                Label(catToken)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(palette.textPrimary)
                                Spacer()
                                Text("Category")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(palette.alertWarningText)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(palette.alertWarningBg)
                                    .cornerRadius(6)
                                Button(action: {
                                    localActivitySelection.categoryTokens.remove(catToken)
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(palette.textMuted)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(palette.surface)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(palette.border, lineWidth: 1)
                            )
                        }
                    }
                }
                #endif
            }
            
            // 1-Tap "Close browser loophole too?" Suggestion Banner
            if !suggestedCompanionDomains.isEmpty {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Close browser loophole too?")
                            .font(.system(size: 13.5, weight: .heavy))
                            .foregroundColor(palette.textPrimary)
                        Text("Also block \(PresetCatalog.formatCompanionDomainsPreview(suggestedCompanionDomains)) in browsers")
                            .font(.system(size: 12))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(2)
                    }
                    
                    Spacer(minLength: 6)
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            for domain in suggestedCompanionDomains {
                                if !selectedTargets.contains(where: { $0.identifier.caseInsensitiveCompare(domain) == .orderedSame }) {
                                    selectedTargets.append(
                                        InterceptionTargetConfig(
                                            identifier: domain,
                                            displayName: domain,
                                            isUrl: true,
                                            action: .motivationCard
                                        )
                                    )
                                }
                            }
                        }
                    }) {
                        Text(suggestedCompanionDomains.count == 1 ? "+ Add" : "+ Add (\(suggestedCompanionDomains.count))")
                            .font(.system(size: 12.5, weight: .heavy))
                            .foregroundColor(palette.buttonOnPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(palette.primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                .background(palette.alertSuccessBg)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(palette.alertSuccessBorder, lineWidth: 1.2)
                )
            }
            
            // Section B: Websites in Browsers
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("WEBSITES IN BROWSERS (OPTIONAL)")
                        .font(.system(size: 11.5, weight: .heavy))
                        .tracking(0.8)
                        .foregroundColor(palette.textMuted)
                    Spacer()
                    if !selectedUrls.isEmpty {
                        Text("\(selectedUrls.count) blocked")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(palette.primary)
                    }
                }
                
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(combinedUrls) { urlItem in
                        let isSelected = selectedTargets.contains(where: { $0.identifier == urlItem.identifier })
                        Button(action: { toggleTarget(urlItem) }) {
                            HStack(spacing: 6) {
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "globe")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(isSelected ? palette.primary : palette.textMuted)
                                Text(urlItem.identifier)
                                    .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                                    .foregroundColor(isSelected ? palette.primary : palette.textPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(isSelected ? palette.primary.opacity(0.14) : palette.card)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(isSelected ? palette.primary : palette.border, lineWidth: isSelected ? 1.5 : 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                Button(action: { showAddCustomUrlSheet = true }) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                        Text("+ Add Custom Website URL")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(palette.alertSuccessBg)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(palette.alertSuccessBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Step 2 of 4: Neutral Radio-Button Purposeful Alternative Selection (Upgrade 3)
    
    private func step2NeutralRadioAlternativesView(showStepHeadline: Bool) -> some View {
        let isFocusHubChosen = (selectedAction == .productivityHub || selectedAction == .directAppSwap)
        let isMotivationCardChosen = (selectedAction == .motivationCard)
        let hubSpaces = HubExperienceType.allCases.filter { $0 != .customMotivationPrompt }
        
        return VStack(alignment: .leading, spacing: 14) {
            if showStepHeadline {
                Text("Select purposeful alternative")
                    .font(.system(size: 23, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("Choose one redirection experience when you reach for a blocked app or website.")
                    .font(.system(size: 13.5))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
            }
            
            // Option Card 1: Focus Hub & App Swap (Radio Option 1)
            VStack(alignment: .leading, spacing: 12) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedAction = .productivityHub
                    }
                }) {
                    HStack(alignment: .top, spacing: 12) {
                        radioIndicator(isSelected: isFocusHubChosen)
                            .padding(.top, 2)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text("✨ Focus Hub & App Swap")
                                    .font(.system(size: 16, weight: .heavy))
                                    .foregroundColor(isFocusHubChosen ? palette.primary : palette.textPrimary)
                                Spacer()
                                if isFocusHubChosen {
                                    Text("\(selectedHubExperiences.count)/3")
                                        .font(.system(size: 11.5, weight: .heavy))
                                        .foregroundColor(palette.primary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(palette.alertSuccessBg)
                                        .clipShape(Capsule())
                                }
                            }
                            Text("Open Verse of the Day, Language Spark, Book Insights, or launch your installed companion app.")
                                .font(.system(size: 12.5))
                                .foregroundColor(palette.textSecondary)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(2)
                        }
                    }
                }
                .buttonStyle(.plain)
                
                if isFocusHubChosen {
                    Divider().background(palette.border.opacity(0.6))
                    
                    Text("Pick 1 to 3 Focus Hub spaces:")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                    
                    VStack(spacing: 8) {
                        ForEach(hubSpaces) { experience in
                            let spaceSelected = selectedHubExperiences.contains(experience)
                            let installedCompanions = HubCompanionAppDetector.installedCompanionApps(for: experience)
                            
                            VStack(alignment: .leading, spacing: 10) {
                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        toggleHubExperience(experience)
                                    }
                                }) {
                                    HStack(alignment: .top, spacing: 10) {
                                        Text(experience.emoji)
                                            .font(.system(size: 19))
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(experience.title)
                                                .font(.system(size: 14.5, weight: .bold))
                                                .foregroundColor(spaceSelected ? palette.primary : palette.textPrimary)
                                                .multilineTextAlignment(.leading)
                                            Text(experience.subtitle)
                                                .font(.system(size: 12))
                                                .foregroundColor(palette.textSecondary)
                                                .multilineTextAlignment(.leading)
                                            if let topCompanion = installedCompanions.first {
                                                Text("✓ Companion app: \(topCompanion.label)")
                                                    .font(.system(size: 10.5, weight: .bold))
                                                    .foregroundColor(palette.primary)
                                                    .padding(.top, 1)
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        Image(systemName: spaceSelected ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundColor(spaceSelected ? palette.primary : palette.textMuted)
                                    }
                                }
                                .buttonStyle(.plain)
                                
                                if spaceSelected && experience == .languageSpark {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 7) {
                                            ForEach(LanguageSparkLanguage.allCases) { lang in
                                                let activeLang = (lang == selectedSparkLanguage)
                                                Button(action: {
                                                    selectedSparkLanguage = lang
                                                    AppGroupStorage.shared.preferredLanguageSpark = lang
                                                }) {
                                                    HStack(spacing: 4) {
                                                        Text(lang.flagEmoji)
                                                        Text(lang.displayName)
                                                            .font(.system(size: 12, weight: activeLang ? .heavy : .semibold))
                                                    }
                                                    .foregroundColor(activeLang ? palette.buttonOnPrimary : palette.textPrimary)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 5)
                                                    .background(activeLang ? palette.primary : palette.card)
                                                    .clipShape(Capsule())
                                                    .overlay(
                                                        Capsule().stroke(activeLang ? palette.primary : palette.border, lineWidth: 1)
                                                    )
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(12)
                            .background(spaceSelected ? palette.primary.opacity(0.10) : palette.card)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(spaceSelected ? palette.primary : palette.border, lineWidth: spaceSelected ? 1.4 : 1)
                            )
                        }
                    }
                }
            }
            .padding(16)
            .background(isFocusHubChosen ? palette.primary.opacity(0.08) : palette.surface)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isFocusHubChosen ? palette.primary : palette.border, lineWidth: isFocusHubChosen ? 1.6 : 1)
            )
            
            // Centered "— OR —" Divider Row
            HStack(spacing: 12) {
                Rectangle()
                    .fill(palette.border)
                    .frame(height: 1)
                Text("OR")
                    .font(.system(size: 11.5, weight: .heavy))
                    .tracking(1.2)
                    .foregroundColor(palette.textMuted)
                Rectangle()
                    .fill(palette.border)
                    .frame(height: 1)
            }
            .padding(.vertical, 2)
            
            // Option Card 2: Motivation Card (Radio Option 2)
            VStack(alignment: .leading, spacing: 12) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedAction = .motivationCard
                    }
                }) {
                    HStack(alignment: .top, spacing: 12) {
                        radioIndicator(isSelected: isMotivationCardChosen)
                            .padding(.top, 2)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text("🧘 Motivation Card")
                                    .font(.system(size: 16, weight: .heavy))
                                    .foregroundColor(isMotivationCardChosen ? palette.primary : palette.textPrimary)
                                Spacer()
                                if isMotivationCardChosen {
                                    Text("\(defaultSelectedCards.count)/3")
                                        .font(.system(size: 11.5, weight: .heavy))
                                        .foregroundColor(palette.primary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(palette.alertSuccessBg)
                                        .clipShape(Capsule())
                                }
                            }
                            Text("Display a short offline habit prompt (e.g., \"Pray\", \"Take a brisk walk\", or your own custom reminder).")
                                .font(.system(size: 12.5))
                                .foregroundColor(palette.textSecondary)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(2)
                        }
                    }
                }
                .buttonStyle(.plain)
                
                if isMotivationCardChosen {
                    Divider().background(palette.border.opacity(0.6))
                    
                    MultiSelectDropdownBox(
                        label: defaultSelectedCards.isEmpty
                            ? "Select 1 to 3 motivation cards"
                            : defaultSelectedCards.joined(separator: ", "),
                        badgeText: "\(defaultSelectedCards.count)/3",
                        items: availableMotivationCards,
                        isItemSelected: { card in defaultSelectedCards.contains(card) },
                        itemLabel: { $0 },
                        onToggleItem: toggleMotivationCard,
                        actionItemLabel: "+ Create custom motivation card",
                        onActionItemClick: { showAddCustomCardSheet = true }
                    )
                    
                    Button(action: { showAddCustomCardSheet = true }) {
                        HStack(spacing: 5) {
                            Image(systemName: "plus.circle.fill")
                            Text("+ Create custom motivation card")
                        }
                        .font(.system(size: 12.5, weight: .heavy))
                        .foregroundColor(palette.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .background(isMotivationCardChosen ? palette.primary.opacity(0.08) : palette.surface)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isMotivationCardChosen ? palette.primary : palette.border, lineWidth: isMotivationCardChosen ? 1.6 : 1)
            )
        }
    }
    
    private func radioIndicator(isSelected: Bool) -> some View {
        ZStack {
            Circle()
                .stroke(isSelected ? palette.primary : palette.textMuted, lineWidth: 2)
                .frame(width: 22, height: 22)
            
            if isSelected {
                Circle()
                    .fill(palette.primary)
                    .frame(width: 22, height: 22)
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(palette.buttonOnPrimary)
            }
        }
    }
    
    // MARK: - Step 3 of 4: 15-Minute Bypass Challenge + Custom Memory Scripture Prompt (Upgrade 8)
    
    private func step3BypassChallengeView(showStepHeadline: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if showStepHeadline {
                Text("15-Minute Bypass Challenge")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("Choose the challenge you must conquer if you urgently need a 15-minute temporary unlock.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Challenge Category (Required)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
                
                SingleSelectDropdownBox(
                    selectedText: challengeCategory?.displayName ?? "Select a Challenge Category",
                    items: ChallengeCategory.allCases,
                    itemLabel: { $0.displayName },
                    onSelectItem: { challengeCategory = $0 }
                )
            }
            
            // Lightweight Inline Memory Verse Prompt Tag when Scripture Typing is selected (Upgrade 8)
            if challengeCategory == .faithScripture {
                Step3MemoryVersePromptTag(
                    settings: appState.memoryScriptureSettings,
                    onSelectSource: { src in appState.setMemoryScriptureSource(src) },
                    onSaveActiveVerse: { ref, txt in appState.saveActiveMemoryScripture(reference: ref, text: txt) }
                )
            }
            
            // Hide Challenge Difficulty whenever a Custom Memory Verse is active (its fixed word length sets difficulty!)
            if !isCustomMemoryVerseHidingDifficulty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Challenge Difficulty")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(palette.textSecondary)
                    
                    SingleSelectDropdownBox(
                        selectedText: "\(challengeDifficulty.displayName) (\(challengeDifficulty.multiplierLabel))",
                        items: ChallengeDifficulty.allCases,
                        itemLabel: { "\($0.displayName) (\($0.multiplierLabel))" },
                        onSelectItem: { challengeDifficulty = $0 }
                    )
                }
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("💡 How Bypass Challenges Work:")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.primary)
                
                Text("• Completing your challenge unlocks the target for exactly 15 minutes, then automatically re-shields at minute 15:00.")
                    .font(.system(size: 12))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frostedCardStyle()
            .padding(.top, 2)
        }
    }
    
    // MARK: - Step 4 of 4: Focus Presets Grid, Custom Hours Collapse, & Monday-First Day Pills (Upgrade 4)
    
    private func step4FocusPresetsAndHoursView(showStepHeadline: Bool, showNameField: Bool = true) -> some View {
        let presetTitles = Set(PresetCatalog.focusWindowPresets.map { $0.title })
        let rawDurationMins = ScheduleEvaluator.calculateScheduleDurationMinutes(
            startTimeMinutes: startTimeMinutes,
            endTimeMinutes: endTimeMinutes
        )
        let durationLabel = ScheduleEvaluator.formatScheduleDurationLabel(durationMinutes: rawDurationMins)
        let isLongDaytime = ScheduleEvaluator.isLongDaytimeSchedule(
            startTimeMinutes: startTimeMinutes,
            endTimeMinutes: endTimeMinutes
        )
        
        return VStack(alignment: .leading, spacing: 14) {
            if showStepHeadline {
                Text("When should this rule run?")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("Pick a proven focus window or set custom hours and active days.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
            }
            
            if showNameField {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Schedule Name")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(palette.textSecondary)
                    
                    TextField("Daily Focus", text: $ruleName)
                        .mtmOutlinedField()
                }
            }
            
            // Collapsible 2-Column Focus Presets Grid vs Custom Start/End Pickers
            if !isCustomHoursMode {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Focus Window Presets")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                    
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(PresetCatalog.focusWindowPresets) { preset in
                            let isSelected = (selectedPresetId == preset.id)
                            Button(action: {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    selectedPresetId = preset.id
                                    startTimeMinutes = preset.startTimeMinutes
                                    endTimeMinutes = preset.endTimeMinutes
                                    isCustomHoursMode = false
                                    if existingSchedule == nil {
                                        ruleName = PresetCatalog.resolveUniqueScheduleName(
                                            proposedName: preset.title,
                                            existingSchedules: existingSchedules
                                        )
                                    }
                                }
                            }) {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text(preset.emoji)
                                            .font(.system(size: 17))
                                        Spacer()
                                        if isSelected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(palette.primary)
                                        }
                                    }
                                    Text(preset.title)
                                        .font(.system(size: 13.5, weight: .heavy))
                                        .foregroundColor(isSelected ? palette.primary : palette.textPrimary)
                                        .lineLimit(1)
                                    Text("\(Theme.formatMinutes(preset.startTimeMinutes)) – \(Theme.formatMinutes(preset.endTimeMinutes))")
                                        .font(.system(size: 11.5, weight: .bold))
                                        .foregroundColor(palette.textSecondary)
                                        .lineLimit(1)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(isSelected ? palette.primary.opacity(0.12) : palette.card)
                                .cornerRadius(14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(isSelected ? palette.primary : palette.border, lineWidth: isSelected ? 1.5 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        
                        // 6th Tile: "Custom" card collapsing the grid into Start/End pickers
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                isCustomHoursMode = true
                                selectedPresetId = nil
                                let trimmed = ruleName.trimmingCharacters(in: .whitespacesAndNewlines)
                                let baseMatchesPreset = presetTitles.contains(trimmed) ||
                                    presetTitles.contains(where: { trimmed.hasPrefix("\($0) (") })
                                if existingSchedule == nil && (trimmed.isEmpty || baseMatchesPreset) {
                                    ruleName = PresetCatalog.resolveUniqueScheduleName(
                                        proposedName: "Daily Focus",
                                        existingSchedules: existingSchedules
                                    )
                                }
                            }
                        }) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("🛠️")
                                    .font(.system(size: 17))
                                Text("Custom")
                                    .font(.system(size: 13.5, weight: .heavy))
                                    .foregroundColor(palette.textPrimary)
                                Text("Pick start & end time")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundColor(palette.textSecondary)
                                    .lineLimit(1)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(palette.card)
                            .cornerRadius(14)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(palette.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Custom Focus Hours (\(durationLabel))")
                            .font(.system(size: 13.5, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                        Spacer()
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                isCustomHoursMode = false
                            }
                        }) {
                            Text("View Presets")
                                .font(.system(size: 12.5, weight: .heavy))
                                .foregroundColor(palette.primary)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    HStack(spacing: 10) {
                        TimePickerCardButton(
                            label: "Start Time",
                            minutesFromMidnight: startTimeMinutes,
                            onClick: { editingTimePicker = .start }
                        )
                        
                        TimePickerCardButton(
                            label: "End Time",
                            minutesFromMidnight: endTimeMinutes,
                            onClick: { editingTimePicker = .end }
                        )
                    }
                }
            }
            
            // 7 Circular Day-of-Week Pills (Monday-First: M T W T F S S)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Active Days")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                    Spacer()
                    Text(ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: Array(activeDaysOfWeek)))
                        .font(.system(size: 12.5, weight: .heavy))
                        .foregroundColor(activeDaysOfWeek.isEmpty ? palette.error : palette.primary)
                }
                
                HStack(spacing: 8) {
                    ForEach(Array(Self.mondayFirstDayPills.enumerated()), id: \.offset) { _, dayItem in
                        let isSelected = activeDaysOfWeek.contains(dayItem.weekday)
                        Button(action: {
                            if isSelected {
                                activeDaysOfWeek.remove(dayItem.weekday)
                            } else {
                                activeDaysOfWeek.insert(dayItem.weekday)
                            }
                        }) {
                            Text(dayItem.shortLabel)
                                .font(.system(size: 13.5, weight: .heavy))
                                .foregroundColor(isSelected ? palette.buttonOnPrimary : palette.textPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(isSelected ? palette.primary : palette.card)
                                .clipShape(Circle())
                                .overlay(
                                    Circle().stroke(isSelected ? palette.primary : palette.border, lineWidth: 1.3)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.top, 2)
            
            // Subtle inline note ONLY when daytime overlap (6:00 AM – 10:00 PM) exceeds 6 hours
            if isLongDaytime {
                HStack(alignment: .top, spacing: 8) {
                    Text("💡")
                        .font(.system(size: 14))
                    Text("Tip: Focusing in 2–4 hour blocks is often easier to sustain than an all-day block.")
                        .font(.system(size: 12))
                        .foregroundColor(palette.textSecondary)
                        .lineSpacing(2)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.surface)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.border, lineWidth: 1)
                )
            }
        }
    }
    
    // MARK: - Actions & Schedule Builder
    
    private func toggleTarget(_ target: InterceptionTargetConfig) {
        if let idx = selectedTargets.firstIndex(where: { $0.identifier == target.identifier }) {
            selectedTargets.remove(at: idx)
        } else {
            selectedTargets.append(target)
        }
    }
    
    private func toggleHubExperience(_ experience: HubExperienceType) {
        if let idx = selectedHubExperiences.firstIndex(of: experience) {
            selectedHubExperiences.remove(at: idx)
        } else {
            if selectedHubExperiences.count < 3 {
                selectedHubExperiences.append(experience)
            } else {
                selectedHubExperiences.removeFirst()
                selectedHubExperiences.append(experience)
            }
        }
    }
    
    private func toggleReplacementApp(_ option: PresetCatalog.ReplacementAppOption) {
        let exists = defaultReplacementApps.contains(where: { $0.scheme == option.scheme })
        if exists {
            if defaultReplacementApps.count > 1 {
                defaultReplacementApps.removeAll { $0.scheme == option.scheme }
            }
        } else {
            if defaultReplacementApps.count < 3 {
                defaultReplacementApps.append(option)
            } else {
                defaultReplacementApps.removeFirst()
                defaultReplacementApps.append(option)
            }
        }
    }
    
    private func toggleMotivationCard(_ card: String) {
        if let idx = defaultSelectedCards.firstIndex(of: card) {
            defaultSelectedCards.remove(at: idx)
        } else {
            if defaultSelectedCards.count < 3 {
                defaultSelectedCards.append(card)
            } else {
                defaultSelectedCards.removeFirst()
                defaultSelectedCards.append(card)
            }
        }
    }
    
    private func handleWizardNextOrSave() {
        if currentStep < Self.totalWizardSteps {
            withAnimation(.easeInOut(duration: 0.2)) {
                currentStep += 1
            }
        } else {
            commitScheduleSave(bypassOverScheduleCheck: false)
        }
    }
    
    private func buildCandidateSchedule() -> MakeTheMostSchedule {
        let chosenAction: InterceptionAction = (selectedAction == .motivationCard) ? .motivationCard : .productivityHub
        let finalHubExperiences: [HubExperienceType]
        if chosenAction == .motivationCard {
            finalHubExperiences = [.customMotivationPrompt]
        } else {
            finalHubExperiences = selectedHubExperiences.isEmpty ? [.verseOfTheDay] : selectedHubExperiences
        }
        
        let primaryCompanion = finalHubExperiences.first?.companionAppCandidates.first
        let finalPkg = primaryCompanion?.scheme ?? "youversion://"
        let finalLbl = primaryCompanion?.label ?? finalHubExperiences[0].shortTitle
        let finalCards = defaultSelectedCards.isEmpty
            ? ["Pray", "Take a brisk walk"]
            : defaultSelectedCards
        
        let syncedTargets = selectedTargets.map { t in
            InterceptionTargetConfig(
                identifier: t.identifier,
                displayName: t.displayName,
                isUrl: t.isUrl,
                action: chosenAction,
                replacementPackageName: finalPkg,
                replacementAppLabel: finalLbl,
                motivationCards: finalCards
            )
        }
        
        let trimmedName = ruleName.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName = PresetCatalog.resolveUniqueScheduleName(
            proposedName: trimmedName.isEmpty ? "Daily Focus" : trimmedName,
            excludingId: existingSchedule?.id,
            existingSchedules: existingSchedules
        )
        
        let tokenData = try? JSONEncoder().encode(localActivitySelection)
        
        return MakeTheMostSchedule(
            id: existingSchedule?.id ?? UUID().uuidString,
            name: resolvedName,
            applySameChoiceToAll: true,
            defaultAction: chosenAction,
            defaultReplacementPackage: finalPkg,
            defaultReplacementLabel: finalLbl,
            defaultMotivationCards: finalCards,
            hubExperiences: finalHubExperiences,
            languageSparkLanguage: selectedSparkLanguage,
            targetConfigs: syncedTargets,
            startTimeMinutes: startTimeMinutes,
            endTimeMinutes: endTimeMinutes,
            activeDaysOfWeek: activeDaysOfWeek.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : Array(activeDaysOfWeek).sorted(),
            challengeCategory: challengeCategory ?? .faithScripture,
            challengeDifficulty: challengeDifficulty,
            isEnabled: existingSchedule?.isEnabled ?? true,
            usesShortcutsAutoSwap: false,
            selectionTokenData: tokenData
        )
    }
    
    private func commitScheduleSave(bypassOverScheduleCheck: Bool) {
        let candidate = buildCandidateSchedule()
        if !bypassOverScheduleCheck && ScheduleEvaluator.shouldWarnAboutOverScheduling(
            startTimeMinutes: candidate.startTimeMinutes,
            endTimeMinutes: candidate.endTimeMinutes,
            activeDaysCount: candidate.activeDaysOfWeek.count,
            selectedTargetsCount: totalSelectedAppsAndWebsites
        ) {
            showOverSchedulingAlert = true
            return
        }
        onSaveSchedule(candidate)
    }
}

// MARK: - Dropdowns & Modals

public struct SingleSelectDropdownBox<T: Identifiable>: View {
    @Environment(\.mtmPalette) private var palette
    public let selectedText: String
    public let items: [T]
    public let itemLabel: (T) -> String
    public let onSelectItem: (T) -> Void
    
    @State private var expanded: Bool = false
    
    public var body: some View {
        VStack(spacing: 6) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.18)) { expanded.toggle() }
            }) {
                HStack {
                    Text(selectedText)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 15)
                .background(palette.card)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(palette.border, lineWidth: 1.5)
                )
            }
            .buttonStyle(.plain)
            
            if expanded {
                VStack(spacing: 0) {
                    ForEach(items) { item in
                        Button(action: {
                            onSelectItem(item)
                            withAnimation(.easeInOut(duration: 0.18)) { expanded = false }
                        }) {
                            HStack {
                                Text(itemLabel(item))
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(palette.textPrimary)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().background(palette.border.opacity(0.5))
                    }
                }
                .background(palette.surface)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(palette.border, lineWidth: 1)
                )
            }
        }
    }
}

public struct MultiSelectDropdownBox<T: Hashable>: View {
    @Environment(\.mtmPalette) private var palette
    public let label: String
    public let badgeText: String
    public let items: [T]
    public let isItemSelected: (T) -> Bool
    public let itemLabel: (T) -> String
    public let onToggleItem: (T) -> Void
    public var actionItemLabel: String? = nil
    public var onActionItemClick: (() -> Void)? = nil
    
    @State private var expanded: Bool = false
    
    public var body: some View {
        VStack(spacing: 6) {
            Button(action: {
                withAnimation(.easeInOut(duration: 0.18)) { expanded.toggle() }
            }) {
                HStack(spacing: 8) {
                    Text(label)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(badgeText)
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(palette.isDark ? palette.primary : Color(hex: 0x065F46))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(palette.alertSuccessBg)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(palette.alertSuccessBorder, lineWidth: 1)
                        )
                    
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 15)
                .background(palette.card)
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(palette.border, lineWidth: 1.5)
                )
            }
            .buttonStyle(.plain)
            
            if expanded {
                VStack(spacing: 0) {
                    ForEach(items, id: \.self) { item in
                        let checked = isItemSelected(item)
                        Button(action: { onToggleItem(item) }) {
                            HStack {
                                Text(itemLabel(item))
                                    .font(.system(size: 15, weight: checked ? .bold : .regular))
                                    .foregroundColor(checked ? palette.primary : palette.textPrimary)
                                Spacer()
                                if checked {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(palette.primary)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(checked ? palette.primary.opacity(0.08) : Color.clear)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().background(palette.border.opacity(0.5))
                    }
                    
                    if let actionLabel = actionItemLabel, let actionClick = onActionItemClick {
                        Button(action: {
                            expanded = false
                            actionClick()
                        }) {
                            HStack {
                                Text(actionLabel)
                                    .font(.system(size: 14, weight: .heavy))
                                    .foregroundColor(palette.warning)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().background(palette.border.opacity(0.5))
                    }
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.18)) { expanded = false }
                    }) {
                        HStack {
                            Spacer()
                            Text("✓ Done Selecting")
                                .font(.system(size: 13.5, weight: .heavy))
                                .foregroundColor(palette.primary)
                            Spacer()
                        }
                        .padding(.vertical, 11)
                        .background(palette.alertSuccessBg.opacity(0.6))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .background(palette.surface)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(palette.border, lineWidth: 1)
                )
            }
        }
    }
}

struct TimePickerCardButton: View {
    @Environment(\.mtmPalette) private var palette
    let label: String
    let minutesFromMidnight: Int
    let onClick: () -> Void
    
    var body: some View {
        Button(action: onClick) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(palette.textSecondary)
                    Text(Theme.formatMinutes(minutesFromMidnight))
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                }
                Spacer()
                Image(systemName: "clock.fill")
                    .font(.system(size: 16))
                    .foregroundColor(palette.primary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(palette.card)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(palette.border, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}

struct TimeWheelPickerModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    let title: String
    let onConfirm: (Int) -> Void
    @State private var selectedDate: Date
    
    /// Anchors hour & minute to TODAY's date in `Calendar.current` (preventing Year-0001 LMT timezone shifts).
    static func dateAnchoredToday(minutesFromMidnight: Int, referenceDate: Date = Date()) -> Date {
        let clamped = ((minutesFromMidnight % 1440) + 1440) % 1440
        let h = clamped / 60
        let m = clamped % 60
        return Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: referenceDate) ?? referenceDate
    }
    
    init(title: String, initialMinutes: Int, onConfirm: @escaping (Int) -> Void) {
        self.title = title
        self.onConfirm = onConfirm
        _selectedDate = State(initialValue: Self.dateAnchoredToday(minutesFromMidnight: initialMinutes))
    }
    
    private var nowMinutes: Int {
        let cal = Calendar.current
        let now = Date()
        return cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Text("Current device time: \(Theme.formatMinutes(nowMinutes))")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
                
                DatePicker("", selection: $selectedDate, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .padding(.horizontal)
                
                Button(action: {
                    let comps = Calendar.current.dateComponents([.hour, .minute], from: selectedDate)
                    let mins = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
                    onConfirm(mins)
                    dismiss()
                }) {
                    Text("Set Time")
                        .primaryButtonStyle()
                }
                .padding(.horizontal, 24)
                
                Spacer()
            }
            .padding(.top, 14)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct AppSearchModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedTargets: [InterceptionTargetConfig]
    let onToggleTarget: (InterceptionTargetConfig) -> Void
    @State private var searchQuery: String = ""
    
    private var filteredApps: [InterceptionTargetConfig] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return PresetCatalog.allSearchableDeviceApps }
        return PresetCatalog.allSearchableDeviceApps.filter {
            $0.displayName.localizedCaseInsensitiveContains(q) ||
            $0.identifier.localizedCaseInsensitiveContains(q)
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                TextField("Search apps...", text: $searchQuery)
                    .mtmOutlinedField()
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(filteredApps) { app in
                            let isSelected = selectedTargets.contains(where: { $0.identifier == app.identifier })
                            Button(action: { onToggleTarget(app) }) {
                                HStack {
                                    Text(PresetCatalog.cleanAppLabel(app.displayName))
                                        .font(.system(size: 15, weight: isSelected ? .bold : .regular))
                                        .foregroundColor(isSelected ? palette.primary : palette.textPrimary)
                                    Spacer()
                                    if isSelected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(palette.primary)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(isSelected ? palette.primary.opacity(0.14) : Color.clear)
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Search Apps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundColor(palette.primary)
                }
            }
        }
    }
}

struct ReplacementAppSearchModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedReplacementApps: [PresetCatalog.ReplacementAppOption]
    let onToggle: (PresetCatalog.ReplacementAppOption) -> Void
    @State private var searchQuery: String = ""
    
    private var filteredApps: [PresetCatalog.ReplacementAppOption] {
        let installed = PresetCatalog.filterInstalledReplacementApps(
            candidates: PresetCatalog.allReplacementApps,
            currentlySelected: selectedReplacementApps,
            isSchemeInstalled: isReplacementSchemeInstalledOnDevice
        )
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return installed }
        return installed.filter {
            $0.label.localizedCaseInsensitiveContains(q)
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Search replacement apps...", text: $searchQuery)
                    .mtmOutlinedField()
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                
                Text("Select 1 to 3 replacement apps (\(selectedReplacementApps.count)/3 selected):")
                    .font(.system(size: 12))
                    .foregroundColor(palette.textSecondary)
                    .padding(.horizontal, 20)
                
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(filteredApps) { app in
                            let isSelected = selectedReplacementApps.contains(where: { $0.scheme == app.scheme })
                            Button(action: { onToggle(app) }) {
                                HStack {
                                    Text(app.label)
                                        .font(.system(size: 15, weight: isSelected ? .bold : .regular))
                                        .foregroundColor(isSelected ? palette.primary : palette.textPrimary)
                                    Spacer()
                                    if isSelected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(palette.primary)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(isSelected ? palette.primary.opacity(0.14) : Color.clear)
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Search Replacement Apps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundColor(palette.primary)
                }
            }
        }
    }
}

struct AddCustomUrlModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    let onAddUrl: (String) -> Void
    @State private var urlInput: String = ""
    @State private var errorText: String? = nil
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Enter a website domain to block in mobile web browsers (e.g., reddit.com or twitch.tv).")
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                
                TextField("e.g. reddit.com", text: $urlInput)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .mtmOutlinedField()
                    .onChange(of: urlInput) { newValue in
                        if newValue.count > PresetCatalog.maxCustomUrlLength {
                            urlInput = String(newValue.prefix(PresetCatalog.maxCustomUrlLength))
                        }
                        errorText = nil
                    }
                
                HStack {
                    Spacer()
                    Text("\(urlInput.count)/\(PresetCatalog.maxCustomUrlLength)")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(urlInput.count >= PresetCatalog.maxCustomUrlLength ? palette.warning : palette.textMuted)
                }
                
                if let err = errorText {
                    Text(err)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.error)
                }
                
                Button(action: {
                    let (valid, result) = PresetCatalog.validateAndNormalizeUrl(urlInput)
                    if valid {
                        onAddUrl(result)
                        dismiss()
                    } else {
                        errorText = result
                    }
                }) {
                    Text("Add Website")
                        .primaryButtonStyle()
                }
                .padding(.top, 4)
                
                Spacer()
            }
            .padding(24)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Add Custom Website")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct AddCustomMotivationCardModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    let onAddCard: (String) -> Void
    @State private var cardInput: String = ""
    @State private var errorText: String? = nil
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Enter a short positive action to replace your habit (e.g., 'Take a walk', 'Drink water', 'Do 20 squats').")
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                
                TextField("e.g. Call my parents", text: $cardInput)
                    .mtmOutlinedField()
                    .onChange(of: cardInput) { newValue in
                        if newValue.count > PresetCatalog.maxCustomCardLength {
                            cardInput = String(newValue.prefix(PresetCatalog.maxCustomCardLength))
                        }
                        errorText = nil
                    }
                
                HStack {
                    Spacer()
                    Text("\(cardInput.count)/\(PresetCatalog.maxCustomCardLength)")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(cardInput.count >= PresetCatalog.maxCustomCardLength ? palette.warning : palette.textMuted)
                }
                
                if let err = errorText {
                    Text(err)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.error)
                }
                
                Button(action: {
                    let trimmed = cardInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.count < 3 {
                        errorText = "Please enter at least 3 characters."
                    } else if trimmed.count > PresetCatalog.maxCustomCardLength {
                        errorText = "Card text must be \(PresetCatalog.maxCustomCardLength) characters or fewer."
                    } else {
                        onAddCard(trimmed)
                        dismiss()
                    }
                }) {
                    Text("Add Card")
                        .primaryButtonStyle()
                }
                .padding(.top, 4)
                
                Spacer()
            }
            .padding(24)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Create Motivation Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
