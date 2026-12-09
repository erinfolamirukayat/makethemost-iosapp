import SwiftUI
import UIKit

/// Dedicated Profile & Settings Screen matching Android v1.0.4 ProfileScreen.kt
public struct ProfileView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    public let onBack: () -> Void
    
    @State private var showEditProfileSheet: Bool = false
    @State private var showTroubleshootingSheet: Bool = false
    @State private var showAppearanceSheet: Bool = false
    @State private var showPrivacyPolicySheet: Bool = false
    @State private var showSignOutPauseModal: Bool = false
    @State private var showDeletePauseModal: Bool = false
    @State private var showFinalDeleteAlert: Bool = false
    
    public init(onBack: @escaping () -> Void = {}) {
        self.onBack = onBack
    }
    
    private var userName: String {
        let raw = appState.userAccount?.fullName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "Member" : raw
    }
    
    private var joinedDateText: String {
        let ms = appState.userAccount?.createdAtMs ?? Int64(Date().timeIntervalSince1970 * 1000)
        let date = Date(timeIntervalSince1970: Double(ms) / 1000.0)
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM yyyy"
        return "Joined \(fmt.string(from: date))"
    }
    
    private var adherencePct: Int {
        Int(appState.complianceReport.combinedAdherencePercentage.rounded())
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // Top Bar: <- Back + "Profile"
            HStack(spacing: 12) {
                Button(action: onBack) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .padding(8)
                }
                Text("Profile")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Hero Header
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(userName)
                                .font(.system(size: 30, weight: .black))
                                .tracking(-0.5)
                                .foregroundColor(palette.textPrimary)
                            
                            Text(joinedDateText)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(palette.textSecondary)
                            
                            HStack(spacing: 4) {
                                Text("MakeTheMost")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundColor(palette.primary)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(palette.primary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .overlay(
                                Capsule().stroke(palette.primary, lineWidth: 1.5)
                            )
                            .padding(.top, 8)
                        }
                        
                        Spacer()
                        
                        // 68pt Circular Initial Avatar
                        ZStack {
                            Circle()
                                .fill(palette.isDark ? Color(hex: 0x1E293B) : Color(hex: 0xE2E8F0))
                                .frame(width: 68, height: 68)
                            Text(String(userName.prefix(1)).uppercased())
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                    
                    // Featured Discipline Score Card
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(palette.primary.opacity(0.15))
                                .frame(width: 46, height: 46)
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(palette.primary)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Discipline Score")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text("\(adherencePct)% monthly focus rate")
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundColor(palette.textSecondary)
                        }
                        
                        Spacer()
                        
                        Text("\(adherencePct)%")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundColor(palette.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(palette.primary.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .padding(18)
                    .frostedCardStyle()
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    
                    // Section: Account (Split Permissions & Troubleshooting)
                    Text("Account")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .padding(.horizontal, 24)
                        .padding(.top, 28)
                        .padding(.bottom, 8)
                    
                    ProfileRowItem(
                        iconName: "person.fill",
                        iconColor: palette.textPrimary,
                        title: "Personal info",
                        subtitle: appState.userAccount?.email.isEmpty == false ? appState.userAccount!.email : "Update display name",
                        onClick: { showEditProfileSheet = true }
                    )
                    
                    ProfileRowItem(
                        iconName: "shield.lefthalf.filled",
                        iconColor: palette.textPrimary,
                        title: "Permissions",
                        subtitle: screenTimeManager.isAuthorized ? "Screen Time protection active" : "Setup & permissions needed",
                        onClick: { appState.currentScreen = .onboarding(isFromDashboard: true) }
                    )
                    
                    ProfileRowItem(
                        iconName: "gearshape.fill",
                        iconColor: palette.textPrimary,
                        title: "Troubleshooting",
                        subtitle: "Diagnose apps not blocking as expected",
                        onClick: { showTroubleshootingSheet = true }
                    )
                    
                    // Section: Preferences
                    Text("Preferences")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .padding(.horizontal, 24)
                        .padding(.top, 24)
                        .padding(.bottom, 8)
                    
                    ProfileRowItem(
                        iconName: "circle.lefthalf.filled",
                        iconColor: palette.textPrimary,
                        title: "Appearance",
                        subtitle: appearanceSubtitle,
                        onClick: { showAppearanceSheet = true }
                    )
                    
                    ProfileRowItem(
                        iconName: "lock.shield.fill",
                        iconColor: palette.textPrimary,
                        title: "Privacy Policy",
                        subtitle: "Screen Time disclosures & data protection",
                        onClick: { showPrivacyPolicySheet = true }
                    )
                    
                    ProfileRowItem(
                        iconName: "trash",
                        iconColor: palette.error,
                        title: "Delete Account & Data",
                        subtitle: "Permanently wipe account and focus history",
                        onClick: { showDeletePauseModal = true }
                    )
                    
                    // Bottom "Sign out" Pill Button (52pt height)
                    Button(action: { showSignOutPauseModal = true }) {
                        Text("Sign out")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(palette.isDark ? Color(hex: 0x1E293B) : Color(hex: 0xF1F5F9))
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 32)
                    
                    // Centered Footer
                    VStack(spacing: 4) {
                        Text("Made with love in New York")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                        Text("Version 1.0.0")
                            .font(.system(size: 11))
                            .foregroundColor(palette.textSecondary.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 28)
                    .padding(.bottom, 40)
                }
            }
        }
        .background(palette.background.ignoresSafeArea())
        .sheet(isPresented: $showEditProfileSheet) {
            EditPersonalInfoModal()
        }
        .sheet(isPresented: $showTroubleshootingSheet) {
            TroubleshootingModalView()
        }
        .sheet(isPresented: $showAppearanceSheet) {
            AppearancePickerModal()
        }
        .sheet(isPresented: $showPrivacyPolicySheet) {
            PrivacyPolicyModal()
        }
        .sheet(isPresented: $showSignOutPauseModal) {
            MindfulSignOutPauseModal {
                showSignOutPauseModal = false
                appState.signOut()
            }
        }
        .sheet(isPresented: $showDeletePauseModal) {
            MindfulDeletePauseModal(
                onTakeChallengeInstead: {
                    showDeletePauseModal = false
                    let firstSchedule = appState.schedules.first
                    appState.currentScreen = .challenge(
                        targetId: "ALL_APPS",
                        targetName: firstSchedule?.name ?? "MakeTheMost Focus",
                        category: firstSchedule?.challengeCategory ?? .cognitiveMath,
                        difficulty: firstSchedule?.challengeDifficulty ?? .medium
                    )
                },
                onProceedToFinalConfirm: {
                    showDeletePauseModal = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showFinalDeleteAlert = true
                    }
                }
            )
        }
        .alert("Final Confirmation: Delete All Data?", isPresented: $showFinalDeleteAlert) {
            Button("Permanently Delete All Data", role: .destructive) {
                appState.deleteAccountAndWipeData()
            }
            Button("Cancel & Keep Account", role: .cancel) {}
        } message: {
            Text("This action is permanent and cannot be undone. Your MakeTheMost account, schedules, and monthly history will be erased from this device and Neon cloud.")
        }
    }
    
    private var appearanceSubtitle: String {
        switch appState.themeMode {
        case "LIGHT": return "Light theme"
        case "DARK": return "Dark theme"
        default: return "System default"
        }
    }
}

private struct ProfileRowItem: View {
    @Environment(\.mtmPalette) private var palette
    let iconName: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let onClick: () -> Void
    
    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 16) {
                Image(systemName: iconName)
                    .font(.system(size: 18))
                    .foregroundColor(iconColor)
                    .frame(width: 26)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(palette.textSecondary)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.textMuted)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Edit Personal Info (Side-by-Side First/Last Name + Read-Only Locked Email)

private struct EditPersonalInfoModal: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    
    @State private var editFirstName: String = ""
    @State private var editLastName: String = ""
    @State private var errorMsg: String? = nil
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // 1. Side-by-side First Name & Last Name (Both Required)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("First Name")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                            TextField("First Name", text: $editFirstName)
                                .textInputAutocapitalization(.words)
                                .mtmOutlinedField()
                                .onChange(of: editFirstName) { _ in errorMsg = nil }
                        }
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Last Name")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                            TextField("Last Name", text: $editLastName)
                                .textInputAutocapitalization(.words)
                                .mtmOutlinedField()
                                .onChange(of: editLastName) { _ in errorMsg = nil }
                        }
                    }
                    
                    // 2. Account Email (STRICTLY READ-ONLY / DISABLED with Lock Icon)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Email Address (Locked)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                        
                        HStack {
                            Text(appState.userAccount?.email ?? "")
                                .font(.system(size: 15))
                                .foregroundColor(palette.textMuted)
                            Spacer()
                            Image(systemName: "lock.fill")
                                .font(.system(size: 14))
                                .foregroundColor(palette.textMuted)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(palette.surface.opacity(0.6))
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(palette.border, lineWidth: 1.5)
                        )
                        
                        Text("Your email address is permanently linked to your account and schedules.")
                            .font(.system(size: 11))
                            .foregroundColor(palette.textSecondary)
                    }
                    
                    if let err = errorMsg {
                        Text(err)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.error)
                    }
                    
                    Button(action: {
                        switch AuthValidators.validateAndCombineName(firstName: editFirstName, lastName: editLastName) {
                        case .failure(let err):
                            errorMsg = err.message
                        case .success(let combinedFullName):
                            appState.updateProfile(
                                fullName: combinedFullName,
                                partnerEmail: appState.userAccount?.partnerEmail ?? ""
                            )
                            dismiss()
                        }
                    }) {
                        Text("Save Changes")
                            .primaryButtonStyle()
                    }
                    .padding(.top, 6)
                }
                .padding(24)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Personal Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
            .onAppear {
                let split = AuthValidators.splitFullName(appState.userAccount?.fullName)
                editFirstName = split.firstName
                editLastName = split.lastName
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Troubleshooting Modal (Shared by Profile -> Troubleshooting & Bottom Dashboard Banner)

public struct TroubleshootingModalView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    
    public init() {}
    
    private let troubleshootingSteps: [String] = [
        "1. Open iOS Settings → Screen Time → verify Screen Time is turned ON and MakeTheMost is toggled ON under Apps With Screen Time Access.",
        "2. In Settings → General → Background App Refresh, keep Background App Refresh ON for MakeTheMost so focus windows and 15-minute relocks trigger on time.",
        "3. Open your MakeTheMost schedule (Step 1 & Step 2) and confirm your distracting apps or website domains are checked inside Apple's Screen Time picker."
    ]
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header row with iOS badge + top-right ✕ close button
            HStack {
                Text("📱 iPhone / iOS")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(palette.alertWarningText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(palette.alertWarningBg)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(palette.alertWarningBorder, lineWidth: 1)
                    )
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                        .frame(width: 30, height: 30)
                        .background(palette.surface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close troubleshooting guide")
            }
            
            Text("Screen Time & Blocking Guide")
                .font(.system(size: 19, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("If MakeTheMost isn't blocking apps as expected, check these quick settings on your iPhone:")
                        .font(.system(size: 13))
                        .foregroundColor(palette.textSecondary)
                        .lineSpacing(2)
                    
                    // Plain-English iOS steps box
                    VStack(alignment: .leading, spacing: 8) {
                        Text("💡 What to check in iOS Settings:")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.alertWarningText)
                        
                        ForEach(troubleshootingSteps, id: \.self) { step in
                            Text(step)
                                .font(.system(size: 12.5))
                                .foregroundColor(palette.textPrimary)
                                .lineSpacing(3)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.alertWarningBg)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(palette.alertWarningBorder, lineWidth: 1)
                    )
                    
                    // Read-only Screen Time Authorization Status Indicator (No duplicate tap-to-set button)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Screen Time Authorization")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text("Auto-checked by iOS")
                                .font(.system(size: 11))
                                .foregroundColor(palette.textSecondary)
                        }
                        
                        Spacer()
                        
                        Text(screenTimeManager.isAuthorized ? "✓ Verified" : "Not Set")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(screenTimeManager.isAuthorized ? palette.alertSuccessText : palette.alertWarningText)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(screenTimeManager.isAuthorized ? palette.alertSuccessBg : palette.alertWarningBg)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(screenTimeManager.isAuthorized ? palette.alertSuccessBorder : palette.alertWarningBorder, lineWidth: 1)
                            )
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(palette.card)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(screenTimeManager.isAuthorized ? palette.primary : palette.border, lineWidth: 1)
                    )
                    
                    // Single Settings Action Button
                    Button(action: openIosSettings) {
                        Text("Open iOS Settings ↗")
                            .primaryButtonStyle()
                    }
                }
            }
        }
        .padding(24)
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            screenTimeManager.checkAuthorizationStatus()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                screenTimeManager.checkAuthorizationStatus()
            }
        }
        .presentationDetents([.height(470), .large])
    }
    
    private func openIosSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
}

private struct AppearancePickerModal: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    
    private let options = [
        ("SYSTEM", "System default"),
        ("LIGHT", "Light theme"),
        ("DARK", "Dark theme")
    ]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 10) {
                ForEach(options, id: \.0) { (key, label) in
                    let isSelected = appState.themeMode == key
                    Button(action: {
                        appState.setThemeMode(key)
                        dismiss()
                    }) {
                        HStack {
                            Text(label)
                                .font(.system(size: 15, weight: isSelected ? .bold : .medium))
                                .foregroundColor(isSelected ? palette.primary : palette.textPrimary)
                            Spacer()
                            if isSelected {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(palette.primary)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(isSelected ? palette.primary.opacity(0.15) : Color.clear)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isSelected ? palette.primary : palette.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(24)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Select Appearance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
        .presentationDetents([.height(310)])
    }
}

private struct PrivacyPolicyModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Privacy & Data Protection")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("1. 100% On-Device Screen Time Privacy\nMakeTheMost uses Apple's FamilyControls, ManagedSettings, and DeviceActivity APIs locally on your iPhone to shield distracting apps and websites during focus windows. App tokens are opaque and never leave your device. MakeTheMost never reads keystrokes, messages, or personal browsing history.")
                        .font(.system(size: 13.5))
                        .foregroundColor(palette.textSecondary)
                        .lineSpacing(3)
                    
                    Text("2. Data Collection & Cloud Sync\n• Account: Your email and name are securely stored for authentication and focus progress.\n• Schedules: Your configured focus schedules stay strictly local on your device.\n• Zero Trackers: We do not sell your personal data, and we do not use third-party advertising tracking SDKs.")
                        .font(.system(size: 13.5))
                        .foregroundColor(palette.textSecondary)
                        .lineSpacing(3)
                    
                    Text("3. Account Deletion & Contact\nYou can permanently erase your account and cloud records anytime via Profile → Delete Account & Data, or contact us at info@celebron.co.")
                        .font(.system(size: 13.5))
                        .foregroundColor(palette.textSecondary)
                        .lineSpacing(3)
                }
                .padding(24)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Privacy Policy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { dismiss() }
                        .foregroundColor(palette.primary)
                }
            }
        }
    }
}

// MARK: - Lighter 5-Second Password-Free Mindful Sign-Out

private struct MindfulSignOutPauseModal: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let onConfirmSignOut: () -> Void
    
    @State private var secondsRemaining: Int = AuthValidators.signOutCoolingSeconds
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    private var focusSummaryText: String {
        let mins = appState.complianceReport.combinedAdheredMinutes
        let pct = Int(appState.complianceReport.combinedAdherencePercentage.rounded())
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            let timeStr = m == 0 ? "\(h) hours" : "\(h)h \(m)m"
            return "You have protected \(timeStr) of focused time this month (\(pct)% adherence)!"
        } else if mins > 0 {
            return "You have protected \(mins) minutes of focused time this month (\(pct)% adherence)!"
        } else {
            return "You have protected 0 hours of focused time this month (\(pct)% adherence)!"
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "bolt.fill")
                    .foregroundColor(palette.warning)
                Text("Mindful Cooling Pause")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(palette.alertSuccessText)
                    Text("Protected Focus Progress")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.alertSuccessText)
                }
                Text(focusSummaryText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.textPrimary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.alertSuccessBg)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(palette.alertSuccessBorder, lineWidth: 1)
            )
            
            Text("Signing out pauses your focus schedules on this device until you sign back in. Take a breath—your schedules stay safely saved on this device.")
                .font(.system(size: 12.5))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Button(action: { dismiss() }) {
                Text("Stay Signed In & Keep Focus")
                    .primaryButtonStyle()
            }
            
            HStack {
                Spacer()
                if secondsRemaining > 0 {
                    Text("Cooling pause active: wait \(secondsRemaining)s before signing out")
                        .font(.system(size: 11.5))
                        .foregroundColor(palette.textSecondary.opacity(0.7))
                } else {
                    Button("I still want to sign out") {
                        onConfirmSignOut()
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(palette.warning)
                }
                Spacer()
            }
            .padding(.top, 2)
            
            Spacer()
        }
        .padding(24)
        .background(palette.background.ignoresSafeArea())
        .onReceive(timer) { _ in
            if secondsRemaining > 0 { secondsRemaining -= 1 }
        }
        .presentationDetents([.height(360)])
    }
}

private struct MindfulDeletePauseModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    let onTakeChallengeInstead: () -> Void
    let onProceedToFinalConfirm: () -> Void
    @State private var secondsRemaining: Int = 10
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "bolt.fill")
                    .foregroundColor(palette.warning)
                Text("Mindful Cooling Pause")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
            }
            
            Text("Urges to quit or delete are often temporary dopamine cravings. Before permanently wiping your habits and focus history, consider taking a short break or a quick challenge instead.")
                .font(.system(size: 13))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
            
            Button(action: onTakeChallengeInstead) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                    Text("Take a 15-Min Challenge Instead")
                }
                .font(.system(size: 13, weight: .heavy))
                .foregroundColor(Color(hex: 0x1E1400))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(palette.warning)
                .cornerRadius(12)
            }
            
            Button(action: { dismiss() }) {
                Text("Keep My Commitment & Go Back")
                    .primaryButtonStyle()
            }
            
            HStack {
                Spacer()
                if secondsRemaining > 0 {
                    Text("Cooling pause active: wait \(secondsRemaining)s before deletion")
                        .font(.system(size: 11))
                        .foregroundColor(palette.textSecondary.opacity(0.65))
                } else {
                    Button("I still want to permanently delete everything") {
                        onProceedToFinalConfirm()
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(palette.error)
                }
                Spacer()
            }
            .padding(.top, 4)
            
            Spacer()
        }
        .padding(24)
        .background(palette.background.ignoresSafeArea())
        .onReceive(timer) { _ in
            if secondsRemaining > 0 { secondsRemaining -= 1 }
        }
        .presentationDetents([.height(360)])
    }
}
