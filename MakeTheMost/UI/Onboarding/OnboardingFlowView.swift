import SwiftUI
import UserNotifications

private enum OnboardingStage {
    case welcome
    case signUp
    case signIn
    case permissions
    case ruleWizard
}

/// Exact 5-Stage Onboarding & Permissions Flow matching Android v1.0.4
public struct OnboardingFlowView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    public let isFromDashboard: Bool
    @State private var currentStage: OnboardingStage
    
    public init(isFromDashboard: Bool = false) {
        self.isFromDashboard = isFromDashboard
        if isFromDashboard {
            _currentStage = State(initialValue: .permissions)
        } else if AppGroupStorage.shared.loadUserAccount() != nil {
            _currentStage = State(initialValue: .permissions)
        } else {
            _currentStage = State(initialValue: .welcome)
        }
    }
    
    public var body: some View {
        Group {
            switch currentStage {
            case .welcome:
                WelcomeStageView(
                    onContinue: { currentStage = .signUp },
                    onSignInClick: { currentStage = .signIn }
                )
                
            case .signUp:
                SignUpStageView(
                    existingAccount: appState.userAccount,
                    onSignedUp: {
                        currentStage = .permissions
                    },
                    onSwitchToSignIn: { currentStage = .signIn },
                    onBack: { currentStage = .welcome }
                )
                
            case .signIn:
                SignInStageView(
                    onSignedIn: {
                        if screenTimeManager.isAuthorized && !appState.schedules.isEmpty {
                            finishOnboardingToDashboard()
                        } else if !screenTimeManager.isAuthorized {
                            currentStage = .permissions
                        } else {
                            finishOnboardingToDashboard()
                        }
                    },
                    onSwitchToSignUp: { currentStage = .signUp },
                    onBack: { currentStage = .welcome }
                )
                
            case .permissions:
                let isExistingUser = isFromDashboard || !appState.schedules.isEmpty
                PermissionsStageView(
                    hasExistingSetup: isExistingUser,
                    primaryButtonText: isExistingUser ? "Back to Dashboard" : "Continue to Setup",
                    onBackToDashboard: finishOnboardingToDashboard,
                    onContinue: {
                        if isExistingUser {
                            finishOnboardingToDashboard()
                        } else {
                            currentStage = .ruleWizard
                        }
                    }
                )
                
            case .ruleWizard:
                RuleSetupView(
                    existingSchedule: nil,
                    existingSchedules: appState.schedules,
                    availableMotivationCards: appState.motivationCards,
                    onAddCustomMotivationCard: { card in
                        appState.addCustomMotivationCard(card)
                    },
                    onSaveSchedule: { newSchedule in
                        _ = appState.saveScheduleIfUnlocked(newSchedule)
                        finishOnboardingToDashboard()
                    },
                    onCancel: finishOnboardingToDashboard
                )
            }
        }
        .background(palette.background.ignoresSafeArea())
    }
    
    private func finishOnboardingToDashboard() {
        AppGroupStorage.shared.hasCompletedOnboarding = true
        appState.currentScreen = .dashboard
    }
}

// MARK: - 1. WELCOME Stage

private struct WelcomeStageView: View {
    @Environment(\.mtmPalette) private var palette
    let onContinue: () -> Void
    let onSignInClick: () -> Void
    
    var body: some View {
        VStack {
            Spacer().frame(height: 30)
            Spacer()
            
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(palette.primary.opacity(0.16))
                        .frame(width: 72, height: 72)
                        .overlay(
                            Circle().stroke(palette.primary.opacity(0.5), lineWidth: 1.5)
                        )
                    
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(palette.primary)
                }
                
                Spacer().frame(height: 8)
                
                Text("MakeTheMost")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("Replace distracting apps & websites with constructive habits. Build focus and track your monthly discipline goal. 100% Free, always.")
                    .font(.system(size: 15))
                    .foregroundColor(palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 8)
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                Button(action: onContinue) {
                    Text("Get Started")
                        .primaryButtonStyle()
                }
                
                Button(action: onSignInClick) {
                    Text("Already have an account? Sign In")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.primary)
                        .padding(.vertical, 6)
                }
            }
        }
        .padding(28)
        .background(palette.background.ignoresSafeArea())
    }
}

// MARK: - 2. SIGN_UP Stage (First/Last Name, Strict Email, 8+ Char Letter+Number Password)

private struct SignUpStageView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    
    let existingAccount: UserAccount?
    let onSignedUp: () -> Void
    let onSwitchToSignIn: () -> Void
    let onBack: () -> Void
    
    @State private var firstName: String
    @State private var lastName: String
    @State private var email: String
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var showPassword: Bool = false
    @State private var showConfirmPassword: Bool = false
    @State private var isLoading: Bool = false
    @State private var errorMsg: String? = nil
    
    init(
        existingAccount: UserAccount?,
        onSignedUp: @escaping () -> Void,
        onSwitchToSignIn: @escaping () -> Void,
        onBack: @escaping () -> Void
    ) {
        self.existingAccount = existingAccount
        self.onSignedUp = onSignedUp
        self.onSwitchToSignIn = onSwitchToSignIn
        self.onBack = onBack
        let split = AuthValidators.splitFullName(existingAccount?.fullName)
        _firstName = State(initialValue: split.firstName)
        _lastName = State(initialValue: split.lastName)
        _email = State(initialValue: existingAccount?.email ?? "")
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    Button("Back", action: onBack)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(palette.textSecondary)
                    Spacer()
                }
                
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(palette.primary.opacity(0.16))
                            .frame(width: 52, height: 52)
                        Image(systemName: "person.fill")
                            .font(.system(size: 24))
                            .foregroundColor(palette.primary)
                    }
                    
                    Text("Create Your Account")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("100% Free • Build lasting focus habits.")
                        .font(.system(size: 13))
                        .foregroundColor(palette.textSecondary)
                }
                .padding(.top, 4)
                
                VStack(spacing: 12) {
                    // Side-by-side First Name & Last Name required fields
                    HStack(spacing: 10) {
                        TextField("First Name", text: $firstName)
                            .textInputAutocapitalization(.words)
                            .mtmOutlinedField()
                            .onChange(of: firstName) { _ in errorMsg = nil }
                        
                        TextField("Last Name", text: $lastName)
                            .textInputAutocapitalization(.words)
                            .mtmOutlinedField()
                            .onChange(of: lastName) { _ in errorMsg = nil }
                    }
                    
                    TextField("Your Email Address", text: $email)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .mtmOutlinedField()
                        .onChange(of: email) { _ in errorMsg = nil }
                    
                    PasswordInputField(
                        placeholder: "Password (8+ chars, letter & number)",
                        text: $password,
                        isVisible: $showPassword
                    )
                    .onChange(of: password) { _ in errorMsg = nil }
                    
                    PasswordInputField(
                        placeholder: "Confirm Password",
                        text: $confirmPassword,
                        isVisible: $showConfirmPassword
                    )
                    .onChange(of: confirmPassword) { _ in errorMsg = nil }
                    
                    if let err = errorMsg {
                        HStack(spacing: 10) {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(palette.error)
                            Text(err)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.error)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.error.opacity(0.12))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(palette.error.opacity(0.35), lineWidth: 1)
                        )
                    }
                }
                .padding(.top, 6)
                
                VStack(spacing: 12) {
                    Button(action: submitSignUp) {
                        if isLoading {
                            ProgressView()
                                .tint(palette.buttonOnPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(palette.primary)
                                .cornerRadius(16)
                        } else {
                            Text("Create Free Account")
                                .primaryButtonStyle()
                        }
                    }
                    .disabled(isLoading)
                    
                    Button(action: onSwitchToSignIn) {
                        Text("Already have an account? Sign In")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.primary)
                    }
                }
                .padding(.top, 12)
            }
            .padding(24)
        }
        .background(palette.background.ignoresSafeArea())
    }
    
    private func submitSignUp() {
        let combinedNameResult = AuthValidators.validateAndCombineName(firstName: firstName, lastName: lastName)
        guard case .success(let combinedFullName) = combinedNameResult else {
            if case .failure(let err) = combinedNameResult {
                errorMsg = err.message
            }
            return
        }
        
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard AuthValidators.isValidEmailAddress(trimmedEmail) else {
            errorMsg = "Please enter a valid email address (e.g. name@example.com)."
            return
        }
        
        if let passwordError = AuthValidators.validateNewPasswordStrength(password) {
            errorMsg = passwordError
            return
        }
        
        if password != confirmPassword {
            errorMsg = "Passwords do not match."
            return
        }
        
        isLoading = true
        errorMsg = nil
        
        let candidateAccount = UserAccount(
            fullName: combinedFullName,
            email: trimmedEmail,
            partnerEmail: "",
            passwordHash: NeonAPIClient.sha256(password)
        )
        
        Task {
            do {
                // Strictly awaits HTTP 200..299 before saving locally
                let verifiedAccount = try await NeonAPIClient.shared.registerUser(account: candidateAccount)
                await MainActor.run {
                    appState.userAccount = verifiedAccount
                    appState.schedules = []
                    appState.dailySummaries = []
                    isLoading = false
                    onSignedUp()
                }
            } catch {
                await MainActor.run {
                    errorMsg = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

// MARK: - 3. SIGN_IN Stage (Legacy Password Compatible, Device-Local Schedules Subtitle)

private struct SignInStageView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    
    let onSignedIn: () -> Void
    let onSwitchToSignUp: () -> Void
    let onBack: () -> Void
    
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var isLoading: Bool = false
    @State private var errorMessage: String? = nil
    @State private var showForgotSheet: Bool = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                HStack {
                    Button("Back", action: onBack)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(palette.textSecondary)
                    Spacer()
                }
                
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(palette.primary.opacity(0.16))
                            .frame(width: 52, height: 52)
                        Image(systemName: "person.fill")
                            .font(.system(size: 24))
                            .foregroundColor(palette.primary)
                    }
                    
                    Text("Welcome Back")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("Sign in to access your account and focus progress on this device.")
                        .font(.system(size: 13))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)
                
                VStack(spacing: 14) {
                    TextField("Your Email Address", text: $email)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .mtmOutlinedField()
                        .onChange(of: email) { _ in errorMessage = nil }
                    
                    PasswordInputField(
                        placeholder: "Password",
                        text: $password,
                        isVisible: $showPassword
                    )
                    .onChange(of: password) { _ in errorMessage = nil }
                    
                    HStack {
                        Spacer()
                        Button("Forgot Password?") {
                            showForgotSheet = true
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(palette.textSecondary)
                    }
                    
                    if let err = errorMessage {
                        HStack(spacing: 10) {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(palette.error)
                            Text(err)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.error)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.error.opacity(0.12))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(palette.error.opacity(0.35), lineWidth: 1)
                        )
                    }
                }
                
                VStack(spacing: 12) {
                    Button(action: submitSignIn) {
                        if isLoading {
                            ProgressView()
                                .tint(palette.buttonOnPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(palette.primary)
                                .cornerRadius(16)
                        } else {
                            Text("Sign In")
                                .primaryButtonStyle()
                        }
                    }
                    .disabled(isLoading)
                    
                    Button(action: onSwitchToSignUp) {
                        Text("Don't have an account? Create one")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.primary)
                    }
                }
                .padding(.top, 16)
            }
            .padding(24)
        }
        .background(palette.background.ignoresSafeArea())
        .sheet(isPresented: $showForgotSheet) {
            ForgotPasswordModal(initialEmail: email)
        }
    }
    
    private func submitSignIn() {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedEmail.isEmpty || password.isEmpty {
            errorMessage = "Please enter your email and password."
            return
        }
        
        // Intentionally NO password strength check here so legacy accounts sign in seamlessly
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                let account = try await NeonAPIClient.shared.login(email: trimmedEmail, password: password)
                await MainActor.run {
                    appState.userAccount = account
                    appState.loadData()
                    appState.showToast("Welcome back, \(account.fullName)!")
                    isLoading = false
                    onSignedIn()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

// MARK: - 4. PERMISSIONS Stage (Uncluttered Core Permissions Screen)

private struct PermissionsStageView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    let hasExistingSetup: Bool
    let primaryButtonText: String
    let onBackToDashboard: () -> Void
    let onContinue: () -> Void
    
    @State private var notificationsAuthorized: Bool = false
    @State private var showDisclosureAlert: Bool = false
    @State private var showShortcutsGuide: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if hasExistingSetup {
                    Button(action: onBackToDashboard) {
                        Text("Back to Dashboard")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(palette.chipBackground)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(palette.chipBorder, lineWidth: 1.5))
                    }
                } else {
                    Spacer().frame(height: 30)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            
            ScrollView {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(palette.primary.opacity(0.16))
                            .frame(width: 60, height: 60)
                        Image(systemName: "shield.lefthalf.filled")
                            .font(.system(size: 28))
                            .foregroundColor(palette.primary)
                    }
                    .padding(.top, 12)
                    
                    Text("Enable Interception")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("100% of app & website blocking runs privately on-device via Apple's Screen Time API. Never reads keystrokes, messages, or browsing history.")
                        .font(.system(size: 13.5))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                        .padding(.bottom, 6)
                    
                    // Core Permission 1: Screen Time Authorization
                    PermissionStatusCard(
                        iconName: "hourglass.badge.plus",
                        title: "1. Screen Time Protection",
                        description: "Required to shield distracting apps & websites during scheduled focus windows (100% on-device).",
                        isActive: screenTimeManager.isAuthorized,
                        buttonTitle: "Authorize Screen Time",
                        onAction: {
                            showDisclosureAlert = true
                        }
                    )
                    
                    // Core Permission 2: Notifications Permission
                    PermissionStatusCard(
                        iconName: "bell.badge.fill",
                        title: "2. Challenge Notifications",
                        description: "Delivers transition banners from the Screen Time shield to open your Bypass Challenge or replacement app.",
                        isActive: notificationsAuthorized,
                        buttonTitle: "Enable Notifications",
                        onAction: requestNotificationsPermission
                    )
                    
                    // Keep initial Onboarding uncluttered with core permissions only;
                    // show optional 0-tap Apple Shortcuts guide only when revisiting Permissions after setup.
                    if hasExistingSetup {
                        Button(action: { showShortcutsGuide = true }) {
                            HStack(spacing: 14) {
                                Image(systemName: "bolt.horizontal.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(palette.primary)
                                
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("0-Tap Apple Shortcuts App Swap (Optional)")
                                        .font(.system(size: 14.5, weight: .bold))
                                        .foregroundColor(palette.textPrimary)
                                    Text("View setup guide for instant zero-click app redirection")
                                        .font(.system(size: 12))
                                        .foregroundColor(palette.textSecondary)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(palette.textMuted)
                            }
                            .padding(16)
                            .frostedCardStyle()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
            }
            
            Button(action: onContinue) {
                Text(primaryButtonText)
                    .primaryButtonStyle()
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            screenTimeManager.checkAuthorizationStatus()
            refreshNotificationStatus()
        }
        .alert("Screen Time Privacy Disclosure", isPresented: $showDisclosureAlert) {
            Button("Continue") {
                Task {
                    await screenTimeManager.requestAuthorization()
                }
            }
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("MakeTheMost uses Apple's FamilyControls & ManagedSettings APIs solely to shield your selected distracting apps and websites during focus windows.\n\n• 100% private and local on your iPhone.\n• Never reads personal data, messages, or browsing history.")
        }
        .sheet(isPresented: $showShortcutsGuide) {
            ShortcutsSetupGuideView()
        }
    }
    
    private func refreshNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let granted = (settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
            DispatchQueue.main.async {
                self.notificationsAuthorized = granted
            }
        }
    }
    
    private func requestNotificationsPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.notificationsAuthorized = granted
            }
        }
    }
}

private struct PermissionStatusCard: View {
    @Environment(\.mtmPalette) private var palette
    let iconName: String
    let title: String
    let description: String
    let isActive: Bool
    let buttonTitle: String
    let onAction: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 10) {
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(isActive ? palette.primary : palette.warning)
                    Text(title)
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                }
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: isActive ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .font(.system(size: 11))
                    Text(isActive ? "Active" : "Action Needed")
                        .font(.system(size: 11, weight: .heavy))
                }
                .foregroundColor(isActive ? palette.alertSuccessText : palette.alertWarningText)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(isActive ? palette.alertSuccessBg : palette.alertWarningBg)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(isActive ? palette.alertSuccessBorder : palette.alertWarningBorder, lineWidth: 1)
                )
            }
            
            Text(description)
                .font(.system(size: 12.5))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(2)
            
            if !isActive {
                Button(action: onAction) {
                    Text(buttonTitle)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(palette.buttonOnPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(palette.primary)
                        .cornerRadius(10)
                }
            }
        }
        .padding(16)
        .frostedCardStyle()
    }
}

// MARK: - Helpers

struct PasswordInputField: View {
    @Environment(\.mtmPalette) private var palette
    let placeholder: String
    @Binding var text: String
    @Binding var isVisible: Bool
    
    var body: some View {
        HStack {
            if isVisible {
                TextField(placeholder, text: $text)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            } else {
                SecureField(placeholder, text: $text)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            
            Button(action: { isVisible.toggle() }) {
                Image(systemName: isVisible ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 15))
                    .foregroundColor(palette.textSecondary)
            }
        }
        .mtmOutlinedField()
    }
}

private struct ForgotPasswordModal: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var resetEmail: String
    @State private var isSending: Bool = false
    @State private var successMsg: String? = nil
    @State private var errorMsg: String? = nil
    
    init(initialEmail: String) {
        _resetEmail = State(initialValue: initialEmail)
    }
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                if let msg = successMsg {
                    Text(msg)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(palette.primary)
                    Text("Please check your inbox (and spam/junk folder) and tap the link to choose a new password. Once updated, you can sign in right here.")
                        .font(.system(size: 13))
                        .foregroundColor(palette.textSecondary)
                    Button(action: { dismiss() }) {
                        Text("Done")
                            .primaryButtonStyle()
                    }
                    .padding(.top, 8)
                } else {
                    Text("Enter your registered email address below. We'll send you a secure link to reset your password.")
                        .font(.system(size: 13))
                        .foregroundColor(palette.textSecondary)
                    
                    TextField("Your Email Address", text: $resetEmail)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .mtmOutlinedField()
                        .onChange(of: resetEmail) { _ in errorMsg = nil }
                    
                    if let err = errorMsg {
                        Text(err)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.error)
                    }
                    
                    Button(action: sendReset) {
                        if isSending {
                            ProgressView()
                                .tint(palette.buttonOnPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(palette.primary)
                                .cornerRadius(16)
                        } else {
                            Text("Send Reset Link")
                                .primaryButtonStyle()
                        }
                    }
                    .disabled(isSending)
                }
                Spacer()
            }
            .padding(24)
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(successMsg != nil ? "Check Your Email" : "Reset Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if successMsg == nil {
                        Button("Cancel") { dismiss() }
                            .foregroundColor(palette.textSecondary)
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
    
    private func sendReset() {
        let trimmed = resetEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        guard AuthValidators.isValidEmailAddress(trimmed) else {
            errorMsg = "Please enter a valid email address."
            return
        }
        isSending = true
        errorMsg = nil
        Task {
            do {
                let msg = try await NeonAPIClient.shared.requestPasswordReset(email: trimmed)
                await MainActor.run {
                    successMsg = msg
                    isSending = false
                }
            } catch {
                await MainActor.run {
                    errorMsg = error.localizedDescription
                    isSending = false
                }
            }
        }
    }
}
