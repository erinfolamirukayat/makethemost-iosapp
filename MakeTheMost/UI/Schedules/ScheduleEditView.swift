import SwiftUI
import FamilyControls

/// 5-Step Schedule Setup Wizard matching Android's RuleSetupScreen.kt
public struct RuleSetupView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    public let existingSchedule: MakeTheMostSchedule?
    public let availableMotivationCards: [String]
    public let onAddCustomMotivationCard: (String) -> Void
    public let onSaveSchedule: (MakeTheMostSchedule) -> Void
    public let onDeleteSchedule: ((String) -> Void)?
    public let onCancel: () -> Void
    
    @State private var currentStep: Int = 1
    
    // Step 1 & 2: Selected Distracting Apps & URLs
    @State private var selectedTargets: [InterceptionTargetConfig]
    
    // Step 3: Purposeful Alternative (Direct App Swap vs Motivation Card)
    @State private var defaultAction: InterceptionAction
    @State private var defaultReplacementApps: [PresetCatalog.ReplacementAppOption]
    @State private var defaultSelectedCards: [String]
    
    // Step 4: Bypass Challenge Category & Difficulty
    @State private var challengeCategory: ChallengeCategory?
    @State private var challengeDifficulty: ChallengeDifficulty
    
    // Step 5: Schedule Name & Active Focus Hours
    @State private var ruleName: String
    @State private var startTimeMinutes: Int
    @State private var endTimeMinutes: Int
    
    // Dialogs & Sheets
    @State private var showAppSearchSheet: Bool = false
    @State private var showFamilyPickerSheet: Bool = false
    @State private var showAddCustomUrlSheet: Bool = false
    @State private var showReplacementSearchSheet: Bool = false
    @State private var showAddCustomCardSheet: Bool = false
    @State private var editingTimePicker: ActiveTimePickerType? = nil
    
    private enum ActiveTimePickerType: Identifiable {
        case start
        case end
        var id: String { self == .start ? "start" : "end" }
    }
    
    public init(
        existingSchedule: MakeTheMostSchedule?,
        availableMotivationCards: [String],
        onAddCustomMotivationCard: @escaping (String) -> Void,
        onSaveSchedule: @escaping (MakeTheMostSchedule) -> Void,
        onDeleteSchedule: ((String) -> Void)? = nil,
        onCancel: @escaping () -> Void
    ) {
        self.existingSchedule = existingSchedule
        self.availableMotivationCards = availableMotivationCards
        self.onAddCustomMotivationCard = onAddCustomMotivationCard
        self.onSaveSchedule = onSaveSchedule
        self.onDeleteSchedule = onDeleteSchedule
        self.onCancel = onCancel
        
        _selectedTargets = State(initialValue: existingSchedule?.targetConfigs ?? [])
        _defaultAction = State(initialValue: existingSchedule?.defaultAction ?? .directAppSwap)
        
        if let existing = existingSchedule {
            let rawSchemes = (existing.defaultReplacementPackage ?? "")
                .split(separator: "|")
                .map { PresetCatalog.iosUrlScheme(for: String($0).trimmingCharacters(in: .whitespaces)) }
                .filter { !$0.isEmpty }
            let rawLabels = (existing.defaultReplacementLabel ?? "")
                .split(separator: "|")
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            let pairs = rawSchemes.enumerated().map { idx, scheme in
                let lbl = idx < rawLabels.count ? rawLabels[idx] : "Bible App (YouVersion)"
                return PresetCatalog.ReplacementAppOption(scheme: scheme, label: lbl)
            }
            _defaultReplacementApps = State(initialValue: Array(pairs.prefix(3)))
            _defaultSelectedCards = State(initialValue: Array(existing.defaultMotivationCards.prefix(3)))
            _challengeCategory = State(initialValue: existing.challengeCategory)
            _challengeDifficulty = State(initialValue: existing.challengeDifficulty)
            _ruleName = State(initialValue: existing.name)
            _startTimeMinutes = State(initialValue: existing.startTimeMinutes)
            _endTimeMinutes = State(initialValue: existing.endTimeMinutes)
        } else {
            _defaultReplacementApps = State(initialValue: [])
            _defaultSelectedCards = State(initialValue: [])
            _challengeCategory = State(initialValue: nil)
            _challengeDifficulty = State(initialValue: .easy)
            _ruleName = State(initialValue: "Daily Focus")
            _startTimeMinutes = State(initialValue: 9 * 60)  // 9:00 AM
            _endTimeMinutes = State(initialValue: 17 * 60)   // 5:00 PM
        }
    }
    
    private var isNextButtonEnabled: Bool {
        switch currentStep {
        case 1:
            return true
        case 2:
            return !selectedTargets.isEmpty
        case 3:
            return defaultAction == .directAppSwap
                ? !defaultReplacementApps.isEmpty
                : !defaultSelectedCards.isEmpty
        case 4:
            return challengeCategory != nil
        case 5:
            return !ruleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                   (startTimeMinutes != endTimeMinutes)
        default:
            return true
        }
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // Top Header + Progress Bar
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Button(action: {
                        if currentStep > 1 {
                            withAnimation(.easeInOut(duration: 0.2)) { currentStep -= 1 }
                        } else {
                            onCancel()
                        }
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text(existingSchedule != nil ? "Edit Schedule" : "New Schedule")
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundColor(palette.textPrimary)
                        }
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 8) {
                        if let existing = existingSchedule, let onDelete = onDeleteSchedule {
                            Button(action: { onDelete(existing.id) }) {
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
                            Text("Dashboard")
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
                
                // Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.border)
                            .frame(height: 5)
                        Capsule()
                            .fill(palette.primary)
                            .frame(width: geo.size.width * (CGFloat(currentStep) / 5.0), height: 5)
                            .animation(.easeInOut(duration: 0.25), value: currentStep)
                    }
                }
                .frame(height: 5)
                
                Text("Step \(currentStep) of 5")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 10)
            
            // Center Step Content
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch currentStep {
                    case 1:
                        step1SelectAppsView
                    case 2:
                        step2SelectUrlsView
                    case 3:
                        step3AlternativesView
                    case 4:
                        step4BypassChallengeView
                    default:
                        step5ScheduleHoursView
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            }
            
            // Bottom Navigation Row
            HStack(spacing: 12) {
                if currentStep > 1 {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) { currentStep -= 1 }
                    }) {
                        Text("Prev")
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
                
                Button(action: handleNextOrSave) {
                    Text(currentStep < 5 ? "Next" : "Save Schedule")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(isNextButtonEnabled ? palette.buttonOnPrimary : palette.textMuted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(isNextButtonEnabled ? palette.primary : palette.border)
                        .clipShape(Capsule())
                }
                .disabled(!isNextButtonEnabled)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(palette.background.ignoresSafeArea())
        .sheet(isPresented: $showAppSearchSheet) {
            AppSearchModal(
                selectedTargets: $selectedTargets,
                onToggleTarget: toggleTarget
            )
        }
        .sheet(isPresented: $showFamilyPickerSheet) {
            FamilyActivityPickerSheet()
        }
        .sheet(isPresented: $showAddCustomUrlSheet) {
            AddCustomUrlModal { domain in
                if !selectedTargets.contains(where: { $0.identifier == domain }) {
                    selectedTargets.append(
                        InterceptionTargetConfig(
                            identifier: domain,
                            displayName: "\(domain) (Web)",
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
                    if updated.count > 3 {
                        updated.removeFirst()
                    }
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
            }
        }
    }
    
    // MARK: - Step 1: Select Distracting Apps
    
    private var step1SelectAppsView: some View {
        let selectedApps = selectedTargets.filter { !$0.isUrl }
        let combinedApps = (PresetCatalog.top10DistractingApps + selectedApps)
            .reduce(into: [InterceptionTargetConfig]()) { acc, item in
                if !acc.contains(where: { $0.identifier == item.identifier }) {
                    acc.append(item)
                }
            }
        let dropdownLabel = selectedApps.isEmpty
            ? "Select Distracting Apps & Games"
            : selectedApps.map { PresetCatalog.cleanAppLabel($0.displayName) }.joined(separator: ", ")
        
        return VStack(alignment: .leading, spacing: 10) {
            Text("Which apps distract you most?")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("Pick the apps and games you want to intercept during focus periods.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Spacer().frame(height: 6)
            
            MultiSelectDropdownBox(
                label: dropdownLabel,
                badgeText: "\(selectedApps.count) selected",
                items: combinedApps,
                isItemSelected: { item in selectedTargets.contains(where: { $0.identifier == item.identifier }) },
                itemLabel: { PresetCatalog.cleanAppLabel($0.displayName) },
                onToggleItem: toggleTarget,
                actionItemLabel: "🔍 Search more apps...",
                onActionItemClick: { showAppSearchSheet = true }
            )
            
            #if !targetEnvironment(simulator)
            Button(action: { showFamilyPickerSheet = true }) {
                HStack(spacing: 8) {
                    Image(systemName: "apps.iphone")
                        .foregroundColor(palette.primary)
                    Text("Choose Installed Apps from iPhone Screen Time")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.primary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(palette.alertSuccessBg)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.alertSuccessBorder, lineWidth: 1)
                )
            }
            .padding(.top, 4)
            #endif
            
            Spacer().frame(height: 6)
            
            Text("Tip: You can select zero apps if you only want to block website URLs in the next step.")
                .font(.system(size: 12))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
        }
    }
    
    // MARK: - Step 2: Select Distracting URLs
    
    private var step2SelectUrlsView: some View {
        let selectedUrls = selectedTargets.filter { $0.isUrl }
        let combinedUrls = (PresetCatalog.top10DistractingUrls + selectedUrls)
            .reduce(into: [InterceptionTargetConfig]()) { acc, item in
                if !acc.contains(where: { $0.identifier == item.identifier }) {
                    acc.append(item)
                }
            }
        let dropdownLabel = selectedUrls.isEmpty
            ? "Select Web URLs"
            : selectedUrls.map { $0.identifier }.joined(separator: ", ")
        
        return VStack(alignment: .leading, spacing: 10) {
            Text("Any distracting websites?")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("Intercept visits to distracting web domains in Safari, Chrome, and other browsers.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Spacer().frame(height: 12)
            
            Text("Web Browser URLs")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(palette.textSecondary)
            
            MultiSelectDropdownBox(
                label: dropdownLabel,
                badgeText: "\(selectedUrls.count) selected",
                items: combinedUrls,
                isItemSelected: { item in selectedTargets.contains(where: { $0.identifier == item.identifier }) },
                itemLabel: { PresetCatalog.cleanAppLabel($0.displayName) },
                onToggleItem: toggleTarget,
                actionItemLabel: "+ Add Custom URL...",
                onActionItemClick: { showAddCustomUrlSheet = true }
            )
            
            if selectedTargets.isEmpty {
                HStack(alignment: .center, spacing: 10) {
                    Text("⚠️")
                        .font(.system(size: 18))
                    Text("Please select at least 1 app (in Step 1) or 1 website domain above to continue.")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(palette.alertWarningText)
                        .lineSpacing(3)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.alertWarningBg)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(palette.alertWarningBorder, lineWidth: 1.5)
                )
                .padding(.top, 8)
            }
        }
    }
    
    // MARK: - Step 3: Select Purposeful Alternative
    
    private var step3AlternativesView: some View {
        let isSwap = (defaultAction == .directAppSwap)
        let isCard = (defaultAction == .motivationCard)
        let availableReplacements = (PresetCatalog.presetReplacementApps + defaultReplacementApps)
            .reduce(into: [PresetCatalog.ReplacementAppOption]()) { acc, item in
                if !acc.contains(where: { $0.scheme == item.scheme }) {
                    acc.append(item)
                }
            }
        
        return VStack(alignment: .leading, spacing: 12) {
            Text("Select purposeful alternative")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("When you attempt to open a distracting app, choose whether to swap them directly with a helpful app or display a mindful prompt card.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Spacer().frame(height: 8)
            
            // Option 1: Direct App Swap (Expandable)
            VStack(alignment: .leading, spacing: 14) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        defaultAction = .directAppSwap
                    }
                }) {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("⚡ Direct App Swap")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(isSwap ? palette.primary : palette.textPrimary)
                            Text("Instantly open a helpful app (like Bible App, Duolingo, or Kindle) instead of the distracting app.")
                                .font(.system(size: 13))
                                .foregroundColor(palette.textSecondary)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(2)
                        }
                        Spacer()
                        if isSwap {
                            Text("✓")
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundColor(palette.primary)
                        }
                    }
                }
                .buttonStyle(.plain)
                
                if isSwap {
                    Divider().background(palette.border.opacity(0.6))
                    
                    Text("Select the Helpful Apps (1 to 3 apps)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                    
                    MultiSelectDropdownBox(
                        label: defaultReplacementApps.isEmpty
                            ? "Select at least 1 replacement app"
                            : defaultReplacementApps.map { $0.label }.joined(separator: ", "),
                        badgeText: "\(defaultReplacementApps.count)/3 selected",
                        items: availableReplacements,
                        isItemSelected: { opt in defaultReplacementApps.contains(where: { $0.scheme == opt.scheme }) },
                        itemLabel: { $0.label },
                        onToggleItem: toggleReplacementApp,
                        actionItemLabel: "🔍 Search more apps...",
                        onActionItemClick: { showReplacementSearchSheet = true }
                    )
                    
                    if defaultReplacementApps.isEmpty {
                        Text("⚠️ Please select at least 1 replacement app to continue.")
                            .font(.system(size: 12))
                            .foregroundColor(palette.warning)
                    }
                }
            }
            .padding(16)
            .background(isSwap ? palette.primary.opacity(0.12) : palette.surface)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSwap ? palette.primary : palette.border, lineWidth: 1)
            )
            
            // Option 2: Motivation Card (Expandable)
            VStack(alignment: .leading, spacing: 14) {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        defaultAction = .motivationCard
                    }
                }) {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("🧘 Motivation Card")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(isCard ? palette.primary : palette.textPrimary)
                            Text("Pause and display a mindful prompt card (Pray, Drink water, Take a walk) with options to focus.")
                                .font(.system(size: 13))
                                .foregroundColor(palette.textSecondary)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(2)
                        }
                        Spacer()
                        if isCard {
                            Text("✓")
                                .font(.system(size: 18, weight: .heavy))
                                .foregroundColor(palette.primary)
                        }
                    }
                }
                .buttonStyle(.plain)
                
                if isCard {
                    Divider().background(palette.border.opacity(0.6))
                    
                    Text("Select Motivation Cards (1 to 3 cards)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                    
                    MultiSelectDropdownBox(
                        label: defaultSelectedCards.isEmpty
                            ? "Select at least 1 motivation card"
                            : defaultSelectedCards.joined(separator: ", "),
                        badgeText: "\(defaultSelectedCards.count)/3 selected",
                        items: availableMotivationCards,
                        isItemSelected: { card in defaultSelectedCards.contains(card) },
                        itemLabel: { $0 },
                        onToggleItem: toggleMotivationCard,
                        actionItemLabel: "+ Add Custom Motivation Card...",
                        onActionItemClick: { showAddCustomCardSheet = true }
                    )
                    
                    if defaultSelectedCards.isEmpty {
                        Text("⚠️ Please select at least 1 motivation card to continue.")
                            .font(.system(size: 12))
                            .foregroundColor(palette.warning)
                    }
                }
            }
            .padding(16)
            .background(isCard ? palette.primary.opacity(0.12) : palette.surface)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isCard ? palette.primary : palette.border, lineWidth: 1)
            )
        }
    }
    
    // MARK: - Step 4: Bypass Challenge & Difficulty
    
    private var step4BypassChallengeView: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Need to open it anyway?")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("Choose a quick challenge you must complete if you urgently need to unlock a blocked app.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Spacer().frame(height: 6)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Select the challenge Category (Required)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
                
                SingleSelectDropdownBox(
                    selectedText: challengeCategory?.displayName ?? "Select a Challenge Category",
                    items: ChallengeCategory.allCases,
                    itemLabel: { $0.displayName },
                    onSelectItem: { challengeCategory = $0 }
                )
            }
            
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
            
            VStack(alignment: .leading, spacing: 6) {
                Text("💡 How Bypass Challenges Work:")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.primary)
                
                Text("• Completing your challenge grants a 15-minute temporary unlock to the target app.")
                    .font(.system(size: 12))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frostedCardStyle()
            .padding(.top, 4)
        }
    }
    
    // MARK: - Step 5: Schedule Name & Active Focus Hours
    
    private var step5ScheduleHoursView: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("When should this rule run?")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("Settings lock once the time window begins. Schedules run daily.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Spacer().frame(height: 6)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Schedule Name")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
                
                TextField("Daily Focus", text: $ruleName)
                    .mtmOutlinedField()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Active Focus Hours")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
                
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
            .padding(.top, 4)
        }
    }
    
    // MARK: - Helpers
    
    private func toggleTarget(_ target: InterceptionTargetConfig) {
        if let idx = selectedTargets.firstIndex(where: { $0.identifier == target.identifier }) {
            selectedTargets.remove(at: idx)
        } else {
            selectedTargets.append(target)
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
        let exists = defaultSelectedCards.contains(card)
        if exists {
            if defaultSelectedCards.count > 1 {
                defaultSelectedCards.removeAll { $0 == card }
            }
        } else {
            if defaultSelectedCards.count < 3 {
                defaultSelectedCards.append(card)
            } else {
                defaultSelectedCards.removeFirst()
                defaultSelectedCards.append(card)
            }
        }
    }
    
    private func handleNextOrSave() {
        if currentStep < 5 {
            withAnimation(.easeInOut(duration: 0.2)) {
                currentStep += 1
            }
        } else {
            let finalPkg = defaultReplacementApps.isEmpty
                ? "youversion://"
                : defaultReplacementApps.map { $0.scheme }.joined(separator: "|")
            let finalLbl = defaultReplacementApps.isEmpty
                ? "Bible App (YouVersion)"
                : defaultReplacementApps.map { $0.label }.joined(separator: "|")
            let finalCards = defaultSelectedCards.isEmpty
                ? ["Pray", "Study the Bible"]
                : defaultSelectedCards
            
            let syncedTargets = selectedTargets.map { t in
                InterceptionTargetConfig(
                    identifier: t.identifier,
                    displayName: t.displayName,
                    isUrl: t.isUrl,
                    action: defaultAction,
                    replacementPackageName: finalPkg,
                    replacementAppLabel: finalLbl,
                    motivationCards: finalCards
                )
            }
            
            let schedule = MakeTheMostSchedule(
                id: existingSchedule?.id ?? UUID().uuidString,
                name: ruleName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Daily Focus" : ruleName.trimmingCharacters(in: .whitespacesAndNewlines),
                applySameChoiceToAll: true,
                defaultAction: defaultAction,
                defaultReplacementPackage: finalPkg,
                defaultReplacementLabel: finalLbl,
                defaultMotivationCards: finalCards,
                targetConfigs: syncedTargets,
                startTimeMinutes: startTimeMinutes,
                endTimeMinutes: endTimeMinutes,
                activeDaysOfWeek: existingSchedule?.activeDaysOfWeek ?? [1, 2, 3, 4, 5, 6, 7],
                challengeCategory: challengeCategory ?? .faithScripture,
                challengeDifficulty: challengeDifficulty,
                isEnabled: true
            )
            onSaveSchedule(schedule)
        }
    }
}

// MARK: - Reusable Dropdowns & Modals matching Android RuleSetupScreen.kt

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
    
    init(title: String, initialMinutes: Int, onConfirm: @escaping (Int) -> Void) {
        self.title = title
        self.onConfirm = onConfirm
        let comps = DateComponents(hour: initialMinutes / 60, minute: initialMinutes % 60)
        _selectedDate = State(initialValue: Calendar.current.date(from: comps) ?? Date())
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                DatePicker("", selection: $selectedDate, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .padding()
                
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
            .padding(.top, 16)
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
                TextField("Search installed apps...", text: $searchQuery)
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
            .navigationTitle("Search All Device Apps")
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
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return PresetCatalog.allReplacementApps }
        return PresetCatalog.allReplacementApps.filter {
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
            VStack(alignment: .leading, spacing: 14) {
                Text("Enter a website domain to block in mobile web browsers (e.g., reddit.com or twitch.tv).")
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                
                TextField("e.g. reddit.com", text: $urlInput)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .mtmOutlinedField()
                    .onChange(of: urlInput) { _ in errorText = nil }
                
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
                    Text("Add URL")
                        .primaryButtonStyle()
                }
                .padding(.top, 6)
                
                Spacer()
            }
            .padding(24)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Add Custom Distracting URL")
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
            VStack(alignment: .leading, spacing: 14) {
                Text("Enter a positive action to replace your habit (e.g., 'Take a walk', 'Drink water', 'Do 20 squats').")
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                
                TextField("e.g. Call my parents", text: $cardInput)
                    .mtmOutlinedField()
                    .onChange(of: cardInput) { _ in errorText = nil }
                
                if let err = errorText {
                    Text(err)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.error)
                }
                
                Button(action: {
                    let trimmed = cardInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.count < 3 {
                        errorText = "Please enter at least 3 characters."
                    } else if trimmed.count > 60 {
                        errorText = "Card text should be under 60 characters."
                    } else {
                        onAddCard(trimmed)
                        dismiss()
                    }
                }) {
                    Text("Add Card")
                        .primaryButtonStyle()
                }
                .padding(.top, 6)
                
                Spacer()
            }
            .padding(24)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Add Custom Motivation Card")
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
