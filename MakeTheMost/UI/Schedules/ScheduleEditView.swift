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

/// Five-Step Paginated Schedule Wizard matching Spec Section 6 & RuleSetupScreen.kt
public struct RuleSetupView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    public let existingSchedule: MakeTheMostSchedule?
    public let existingSchedules: [MakeTheMostSchedule]
    public let availableMotivationCards: [String]
    public let onAddCustomMotivationCard: (String) -> Void
    public let onSaveSchedule: (MakeTheMostSchedule) -> Void
    public let onDeleteSchedule: ((String) -> Void)?
    public let onCancel: () -> Void
    
    @State private var currentStep: Int = 1
    
    // Step 1 & 2: Per-Schedule Isolated FamilyActivitySelection (never bleeds across schedules!) & Websites
    @State private var localActivitySelection: FamilyActivitySelection
    @State private var selectedTargets: [InterceptionTargetConfig]
    
    // Step 3: Unified Productivity Hub Experiences (1 to 3 experiences + Language Spark choice + Custom Prompts)
    @State private var selectedHubExperiences: [HubExperienceType]
    @State private var selectedSparkLanguage: LanguageSparkLanguage
    @State private var defaultReplacementApps: [PresetCatalog.ReplacementAppOption]
    @State private var defaultSelectedCards: [String]
    
    // Step 4: 15-Minute Bypass Challenge
    @State private var challengeCategory: ChallengeCategory?
    @State private var challengeDifficulty: ChallengeDifficulty
    
    // Step 5: Schedule Name (auto-incrementing) & Active Hours
    @State private var ruleName: String
    @State private var startTimeMinutes: Int
    @State private var endTimeMinutes: Int
    
    // Modals & Pickers
    @State private var showFamilyPickerSheet: Bool = false
    @State private var showAppSearchSheet: Bool = false
    @State private var showAddCustomUrlSheet: Bool = false
    @State private var showReplacementSearchSheet: Bool = false
    @State private var showAddCustomCardSheet: Bool = false
    @State private var showShortcutsSetupSheet: Bool = false
    @State private var didOpenShortcutsInWizard: Bool = false
    @State private var usesShortcutsAutoSwap: Bool = AppGroupStorage.shared.isShortcutsAutoSwapEnabled
    @State private var editingTimePicker: ActiveTimePickerType? = nil
    
    private enum ActiveTimePickerType: Identifiable {
        case start
        case end
        var id: String { self == .start ? "start" : "end" }
    }
    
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
        
        _selectedTargets = State(initialValue: existingSchedule?.targetConfigs ?? [])
        
        if let existing = existingSchedule {
            if let tokenData = existing.selectionTokenData,
               let decodedSelection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: tokenData) {
                _localActivitySelection = State(initialValue: decodedSelection)
            } else {
                _localActivitySelection = State(initialValue: FamilyActivitySelection())
            }
            let rawSchemes = (existing.defaultReplacementPackage ?? "")
                .split(separator: "|")
                .map { PresetCatalog.iosUrlScheme(for: String($0).trimmingCharacters(in: .whitespaces)) }
                .filter { !$0.isEmpty }
            let rawLabels = (existing.defaultReplacementLabel ?? "")
                .split(separator: "|")
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            let pairs = rawSchemes.enumerated().map { idx, scheme in
                let lbl = idx < rawLabels.count ? rawLabels[idx] : "YouVersion Bible"
                return PresetCatalog.ReplacementAppOption(scheme: scheme, label: lbl)
            }
            _selectedHubExperiences = State(initialValue: Array(existing.hubExperiences.prefix(3)))
            _selectedSparkLanguage = State(initialValue: existing.languageSparkLanguage)
            _defaultReplacementApps = State(initialValue: Array(pairs.prefix(3)))
            _defaultSelectedCards = State(initialValue: Array(existing.defaultMotivationCards.prefix(3)))
            _challengeCategory = State(initialValue: existing.challengeCategory)
            _challengeDifficulty = State(initialValue: existing.challengeDifficulty)
            _ruleName = State(initialValue: existing.name)
            _startTimeMinutes = State(initialValue: existing.startTimeMinutes)
            _endTimeMinutes = State(initialValue: existing.endTimeMinutes)
            _usesShortcutsAutoSwap = State(initialValue: existing.usesShortcutsAutoSwap || AppGroupStorage.shared.isShortcutsAutoSwapEnabled)
        } else {
            // Brand-new schedule ALWAYS starts with 0 apps selected (isolated from any other schedule!)
            _localActivitySelection = State(initialValue: FamilyActivitySelection())
            _selectedHubExperiences = State(initialValue: [])
            _selectedSparkLanguage = State(initialValue: AppGroupStorage.shared.preferredLanguageSpark)
            _defaultReplacementApps = State(initialValue: [])
            _defaultSelectedCards = State(initialValue: [])
            _challengeCategory = State(initialValue: nil)
            _challengeDifficulty = State(initialValue: .easy)
            _ruleName = State(initialValue: PresetCatalog.nextDefaultScheduleName(existingSchedules: existingSchedules))
            _startTimeMinutes = State(initialValue: 9 * 60)
            _endTimeMinutes = State(initialValue: 17 * 60)
        }
    }
    
    private var familyPickerTokenCount: Int {
        localActivitySelection.applicationTokens.count +
        localActivitySelection.categoryTokens.count +
        localActivitySelection.webDomainTokens.count
    }
    
    private var totalSelectedAppsAndWebsites: Int {
        selectedTargets.count + familyPickerTokenCount
    }
    
    private var selectedAppsSummaryForShortcuts: String? {
        let namedApps = selectedTargets.filter { !$0.isUrl }.map { PresetCatalog.cleanAppLabel($0.displayName) }
        if !namedApps.isEmpty {
            return namedApps.joined(separator: ", ")
        }
        let nativeAppCount = localActivitySelection.applicationTokens.count
        if nativeAppCount > 0 {
            return "your \(nativeAppCount) selected \(nativeAppCount == 1 ? "app" : "apps")"
        }
        return nil
    }
    
    private var isNextButtonEnabled: Bool {
        switch currentStep {
        case 1:
            return true
        case 2:
            return totalSelectedAppsAndWebsites > 0
        case 3:
            guard !selectedHubExperiences.isEmpty else { return false }
            if selectedHubExperiences.contains(.customMotivationPrompt) && defaultSelectedCards.isEmpty {
                return false
            }
            return true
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
            // Top Bar: Title, Delete (if editing), "Cancel" pill top-right, Step X of 5 progress bar
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(existingSchedule != nil ? "Edit Schedule" : "New Schedule")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                    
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
            
            // Scrollable Center Step Content (One Step Per Screen)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch currentStep {
                    case 1:
                        step1SelectAppsView
                    case 2:
                        step2SelectWebsitesView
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
            
            // Sticky Bottom "Back" + "Next" / "Save Schedule" Pill Buttons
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
                    .frame(width: 115)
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
        .onAppear {
            if let existing = existingSchedule, !ScheduleEvaluator.canEditScheduleSettings(schedule: existing, now: Date()) {
                onCancel()
            }
        }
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
        .sheet(isPresented: $showShortcutsSetupSheet) {
            ShortcutsSetupGuideView(
                selectedAppsSummary: selectedAppsSummaryForShortcuts,
                onOpenedShortcuts: {
                    didOpenShortcutsInWizard = true
                    usesShortcutsAutoSwap = true
                    AppGroupStorage.shared.isShortcutsAutoSwapEnabled = true
                }
            )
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
    
    // MARK: - Step 1 of 5: Select Distracting Apps (Single Field Matching Android 1:1)
    
    private var step1SelectAppsView: some View {
        let selectedApps = selectedTargets.filter { !$0.isUrl }
        let appTokenCount = localActivitySelection.applicationTokens.count
        let categoryTokenCount = localActivitySelection.categoryTokens.count
        let totalNativeSelected = appTokenCount + categoryTokenCount
        let combinedApps = (PresetCatalog.top10DistractingApps + selectedApps)
            .reduce(into: [InterceptionTargetConfig]()) { acc, item in
                if !acc.contains(where: { $0.identifier == item.identifier }) {
                    acc.append(item)
                }
            }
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
        
        return VStack(alignment: .leading, spacing: 14) {
            Text("Which apps distract you most?")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("Pick the apps and games you want to intercept during focus periods.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            #if targetEnvironment(simulator)
            // Simulator (Appetize.io): Single field showing Top 10 popular apps + "🔍 Search more apps..." as 11th entry
            // (iOS Simulator has 0 installed App Store apps and stubs Apple's FamilyActivityPicker daemon)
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
            // Physical iPhone: Single field opening Apple's Screen Time FamilyActivityPicker
            // (Apple requires selection via FamilyActivityPicker to issue real ApplicationTokens & list installed apps)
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
            
            // Flat list of selected apps & categories right on Step 1 (with 1-tap remove)
            if !localActivitySelection.applicationTokens.isEmpty || !localActivitySelection.categoryTokens.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Selected Apps (\(totalNativeSelected))")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                    
                    ForEach(Array(localActivitySelection.applicationTokens), id: \.self) { appToken in
                        HStack {
                            Label(appToken)
                                .font(.system(size: 14, weight: .semibold))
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
                        .padding(.vertical, 10)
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
                                .font(.system(size: 14, weight: .semibold))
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
                        .padding(.vertical, 10)
                        .background(palette.surface)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(palette.border, lineWidth: 1)
                        )
                    }
                }
                .padding(.top, 4)
            }
            #endif
            
            Text("Tip: You can select zero apps if you only want to block website URLs in the next step.")
                .font(.system(size: 12))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
        }
    }
    
    // MARK: - Step 2 of 5: Select Distracting Websites (Toggle Chips + "+ Add Custom Website")
    
    private var step2SelectWebsitesView: some View {
        let selectedUrls = selectedTargets.filter { $0.isUrl }
        let combinedUrls = (PresetCatalog.top10DistractingUrls + selectedUrls)
            .reduce(into: [InterceptionTargetConfig]()) { acc, item in
                if !acc.contains(where: { $0.identifier == item.identifier }) {
                    acc.append(item)
                }
            }
        
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Any distracting websites?")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                Spacer()
            }
            
            Text("Tap to toggle distracting web domains to shield in Safari and mobile browsers.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            // 2-Column Adaptive Grid of Toggle Chips for Top Distracting Domains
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
                        .padding(.vertical, 12)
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
            .padding(.top, 4)
            
            // "+ Add Custom Website" Button
            Button(action: { showAddCustomUrlSheet = true }) {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text("+ Add Custom Website")
                }
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(palette.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(palette.alertSuccessBg)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.alertSuccessBorder, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            
            if totalSelectedAppsAndWebsites == 0 {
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
            }
        }
    }
    
    // MARK: - Step 3 of 5: Unified Focus Hub Experiences (Including Custom User-Typed Prompts)
    
    private var step3AlternativesView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Choose purposeful experience")
                    .font(.system(size: 23, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Spacer()
                
                Text("\(selectedHubExperiences.count)/3")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundColor(palette.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(palette.alertSuccessBg)
                    .clipShape(Capsule())
            }
            
            Text("Pick 1 to 3 Focus Hub spaces to open immediately inside MakeTheMost whenever you reach for a distracting app.")
                .font(.system(size: 13.5))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            VStack(spacing: 10) {
                ForEach(HubExperienceType.allCases) { experience in
                    let isSelected = selectedHubExperiences.contains(experience)
                    let installedCompanions = HubCompanionAppDetector.installedCompanionApps(for: experience)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                toggleHubExperience(experience)
                            }
                        }) {
                            HStack(alignment: .top, spacing: 12) {
                                Text(experience.emoji)
                                    .font(.system(size: 22))
                                    .padding(.top, 1)
                                
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(experience.title)
                                        .font(.system(size: 15.5, weight: .bold))
                                        .foregroundColor(isSelected ? palette.primary : palette.textPrimary)
                                        .multilineTextAlignment(.leading)
                                    
                                    Text(experience.subtitle)
                                        .font(.system(size: 12.5))
                                        .foregroundColor(palette.textSecondary)
                                        .multilineTextAlignment(.leading)
                                        .lineSpacing(2)
                                    
                                    if let topCompanion = installedCompanions.first {
                                        Text("✓ Optional 1-tap open: \(topCompanion.label)")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(palette.primary)
                                            .padding(.top, 2)
                                    }
                                }
                                
                                Spacer()
                                
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(isSelected ? palette.primary : palette.textMuted)
                            }
                        }
                        .buttonStyle(.plain)
                        
                        // Inline Target Language Picker when Language Spark is selected
                        if isSelected && experience == .languageSpark {
                            Divider().background(palette.border.opacity(0.6))
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Language to Practice:")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(palette.textSecondary)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(LanguageSparkLanguage.allCases) { lang in
                                            let activeLang = (lang == selectedSparkLanguage)
                                            Button(action: {
                                                selectedSparkLanguage = lang
                                                AppGroupStorage.shared.preferredLanguageSpark = lang
                                            }) {
                                                HStack(spacing: 4) {
                                                    Text(lang.flagEmoji)
                                                    Text(lang.displayName)
                                                        .font(.system(size: 12.5, weight: activeLang ? .heavy : .semibold))
                                                }
                                                .foregroundColor(activeLang ? palette.buttonOnPrimary : palette.textPrimary)
                                                .padding(.horizontal, 11)
                                                .padding(.vertical, 6)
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
                        
                        // Inline Preset + Custom User-Typed Prompts Picker when Personal Prompt is selected
                        if isSelected && experience == .customMotivationPrompt {
                            Divider().background(palette.border.opacity(0.6))
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Select or Type Your Own Prompts (1 to 3)")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                                
                                MultiSelectDropdownBox(
                                    label: defaultSelectedCards.isEmpty
                                        ? "Select or add a custom prompt"
                                        : defaultSelectedCards.joined(separator: ", "),
                                    badgeText: "\(defaultSelectedCards.count)/3",
                                    items: availableMotivationCards,
                                    isItemSelected: { card in defaultSelectedCards.contains(card) },
                                    itemLabel: { $0 },
                                    onToggleItem: toggleMotivationCard,
                                    actionItemLabel: "+ Type Your Own Custom Prompt",
                                    onActionItemClick: { showAddCustomCardSheet = true }
                                )
                                
                                Button(action: { showAddCustomCardSheet = true }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "plus.circle.fill")
                                        Text("+ Type Your Own Custom Prompt")
                                    }
                                    .font(.system(size: 12.5, weight: .heavy))
                                    .foregroundColor(palette.primary)
                                }
                                .buttonStyle(.plain)
                                
                                if defaultSelectedCards.isEmpty {
                                    Text("⚠️ Please select or type at least 1 prompt to continue.")
                                        .font(.system(size: 11.5))
                                        .foregroundColor(palette.warning)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(isSelected ? palette.primary.opacity(0.11) : palette.surface)
                    .cornerRadius(15)
                    .overlay(
                        RoundedRectangle(cornerRadius: 15)
                            .stroke(isSelected ? palette.primary : palette.border, lineWidth: isSelected ? 1.5 : 1)
                    )
                }
            }
            .padding(.top, 4)
            
            // Optional 0-Tap Apple Shortcuts Auto-Open Card
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("0-Tap Auto-Open via Apple Shortcuts (Optional)", systemImage: "bolt.horizontal.circle.fill")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(palette.primary)
                    
                    Spacer()
                    
                    if didOpenShortcutsInWizard || usesShortcutsAutoSwap {
                        Text("✓ Active")
                            .font(.system(size: 10.5, weight: .heavy))
                            .foregroundColor(palette.alertSuccessText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(palette.alertSuccessBg)
                            .clipShape(Capsule())
                    }
                }
                
                Text("Link \(selectedAppsSummaryForShortcuts ?? "your distracting apps") in Apple Shortcuts so MakeTheMost opens your Focus Hub automatically with 0 taps.")
                    .font(.system(size: 12))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(2)
                
                Button(action: { showShortcutsSetupSheet = true }) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 12.5, weight: .bold))
                        Text(didOpenShortcutsInWizard ? "Open Apple Shortcuts Again ↗" : "Add Distracting Apps to Apple Shortcuts ↗")
                            .font(.system(size: 12.5, weight: .heavy))
                    }
                    .foregroundColor(palette.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(palette.alertSuccessBg)
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(palette.alertSuccessBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                
                Toggle(isOn: Binding(
                    get: { usesShortcutsAutoSwap },
                    set: { newVal in
                        usesShortcutsAutoSwap = newVal
                        AppGroupStorage.shared.isShortcutsAutoSwapEnabled = newVal
                    }
                )) {
                    Text("Shortcuts Set Up (Hide iOS Screen Time Screen)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                }
                .tint(palette.primary)
                .padding(.top, 2)
            }
            .padding(14)
            .frostedCardStyle()
            .padding(.top, 4)
        }
    }
    
    // MARK: - Step 4 of 5: 15-Minute Bypass Challenge
    
    private var step4BypassChallengeView: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("15-Minute Bypass Challenge")
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("Choose the challenge you must conquer if you urgently need a 15-minute temporary unlock.")
                .font(.system(size: 14))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Spacer().frame(height: 6)
            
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
                
                Text("• Completing your challenge unlocks the target for exactly 15 minutes, then automatically re-shields at minute 15:00.")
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
    
    // MARK: - Step 5 of 5: Schedule Name & Active Hours
    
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
    
    // MARK: - Actions
    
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
            if experience == .customMotivationPrompt && defaultSelectedCards.isEmpty {
                defaultSelectedCards = [availableMotivationCards.first ?? "Pray"]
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
            let finalHubExperiences = selectedHubExperiences.isEmpty ? [.verseOfTheDay] : selectedHubExperiences
            let primaryCompanion = finalHubExperiences.first?.companionAppCandidates.first
            let finalPkg = primaryCompanion?.scheme ?? "youversion://"
            let finalLbl = primaryCompanion?.label ?? finalHubExperiences[0].shortTitle
            let finalCards = defaultSelectedCards.isEmpty
                ? ["Pray", "Study the Bible"]
                : defaultSelectedCards
            
            let syncedTargets = selectedTargets.map { t in
                InterceptionTargetConfig(
                    identifier: t.identifier,
                    displayName: t.displayName,
                    isUrl: t.isUrl,
                    action: .productivityHub,
                    replacementPackageName: finalPkg,
                    replacementAppLabel: finalLbl,
                    motivationCards: finalCards
                )
            }
            
            let trimmedName = ruleName.trimmingCharacters(in: .whitespacesAndNewlines)
            let resolvedName = trimmedName.isEmpty
                ? PresetCatalog.nextDefaultScheduleName(existingSchedules: existingSchedules)
                : trimmedName
            
            let tokenData = try? JSONEncoder().encode(localActivitySelection)
            
            let schedule = MakeTheMostSchedule(
                id: existingSchedule?.id ?? UUID().uuidString,
                name: resolvedName,
                applySameChoiceToAll: true,
                defaultAction: .productivityHub,
                defaultReplacementPackage: finalPkg,
                defaultReplacementLabel: finalLbl,
                defaultMotivationCards: finalCards,
                hubExperiences: finalHubExperiences,
                languageSparkLanguage: selectedSparkLanguage,
                targetConfigs: syncedTargets,
                startTimeMinutes: startTimeMinutes,
                endTimeMinutes: endTimeMinutes,
                activeDaysOfWeek: existingSchedule?.activeDaysOfWeek ?? [1, 2, 3, 4, 5, 6, 7],
                challengeCategory: challengeCategory ?? .faithScripture,
                challengeDifficulty: challengeDifficulty,
                isEnabled: true,
                usesShortcutsAutoSwap: usesShortcutsAutoSwap,
                selectionTokenData: tokenData
            )
            AppGroupStorage.shared.isShortcutsAutoSwapEnabled = usesShortcutsAutoSwap
            onSaveSchedule(schedule)
        }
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
                    Text("Add Website")
                        .primaryButtonStyle()
                }
                .padding(.top, 6)
                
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
