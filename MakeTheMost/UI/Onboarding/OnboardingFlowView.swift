import SwiftUI

private enum OnboardingStage {
    case welcome
    case signUp
    case signIn
    case permissions
    case ruleWizard
}

/// Multi-stage Onboarding matching Android's OnboardingFlowScreen.kt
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
                    onGetStarted: { currentStage = .signUp },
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

// MARK: - Stage 1: Welcome

private struct WelcomeStageView: View {
    @Environment(\.mtmPalette) private var palette
    let onGetStarted: () -> Void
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
                Button(action: onGetStarted) {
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

// MARK: - Stage 2: Sign Up

private struct SignUpStageView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    
    let existingAccount: UserAccount?
    let onSignedUp: () -> Void
    let onSwitchToSignIn: () -> Void
    let onBack: () -> Void
    
    @State private var fullName: String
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
        _fullName = State(initialValue: existingAccount?.fullName ?? "")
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
                    TextField("Full Name", text: $fullName)
                        .mtmOutlinedField()
                        .onChange(of: fullName) { _ in errorMsg = nil }
                    
                    TextField("Your Email Address", text: $email)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .mtmOutlinedField()
                        .onChange(of: email) { _ in errorMsg = nil }
                    
                    PasswordInputField(
                        placeholder: "Password",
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
                        Text(err)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.error)
                            .frame(maxWidth: .infinity, alignment: .leading)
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
        let trimmedName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        if trimmedName.isEmpty {
            errorMsg = "Please enter your full name."
            return
        }
        if trimmedEmail.isEmpty || !trimmedEmail.contains("@") {
            errorMsg = "Please enter a valid email address."
            return
        }
        if password.count < 4 {
            errorMsg = "Password must be at least 4 characters."
            return
        }
        if password != confirmPassword {
            errorMsg = "Passwords do not match."
            return
        }
        
        isLoading = true
        errorMsg = nil
        
        Task {
            let newAccount = UserAccount(
                fullName: trimmedName,
                email: trimmedEmail,
                partnerEmail: "",
                passwordHash: NeonAPIClient.sha256(password)
            )
            _ = try? await NeonAPIClient.shared.syncUser(account: newAccount)
            await MainActor.run {
                AppGroupStorage.shared.saveUserAccount(newAccount)
                appState.userAccount = newAccount
                isLoading = false
                onSignedUp()
            }
        }
    }
}

// MARK: - Stage 3: Sign In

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
                    
                    Text("Sign in to restore your schedules and settings.")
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

// MARK: - Stage 4: Permissions & App Swap Setup

private struct PermissionsStageView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    let hasExistingSetup: Bool
    let primaryButtonText: String
    let onBackToDashboard: () -> Void
    let onContinue: () -> Void
    
    @State private var showDisclosureAlert: Bool = false
    @State private var showShortcutsGuide: Bool = false
    
    var body: some View {
        VStack {
            HStack {
                Spacer()
                if hasExistingSetup {
                    Button(action: onBackToDashboard) {
                        Text("Dashboard")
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
            
            Spacer()
            
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(palette.primary.opacity(0.16))
                        .frame(width: 60, height: 60)
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 28))
                        .foregroundColor(palette.primary)
                }
                
                Text("Enable Focus Permissions")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("MakeTheMost uses Apple's Screen Time Shield API to intercept distracting apps and display your purposeful alternatives locally on-device.")
                    .font(.system(size: 14))
                    .foregroundColor(palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                
                // Permission Row 1: Screen Time
                Button(action: {
                    if !screenTimeManager.isAuthorized {
                        showDisclosureAlert = true
                    }
                }) {
                    HStack(spacing: 14) {
                        Image(systemName: screenTimeManager.isAuthorized ? "checkmark.circle.fill" : "shield.fill")
                            .font(.system(size: 22))
                            .foregroundColor(screenTimeManager.isAuthorized ? palette.primary : palette.warning)
                        
                        VStack(alignment: .leading, spacing: 3) {
                            Text("1. Screen Time Interception")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text(screenTimeManager.isAuthorized ? "Active & enabled" : "Tap to authorize FamilyControls shield")
                                .font(.system(size: 12))
                                .foregroundColor(screenTimeManager.isAuthorized ? palette.primary : palette.textSecondary)
                        }
                        
                        Spacer()
                        
                        if !screenTimeManager.isAuthorized {
                            Text("Enable")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundColor(palette.buttonOnPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(palette.primary)
                                .cornerRadius(8)
                        }
                    }
                    .padding(16)
                    .frostedCardStyle()
                }
                .buttonStyle(.plain)
                
                // Optional Row 2: Instant Zero-Click Shortcuts Automation
                Button(action: { showShortcutsGuide = true }) {
                    HStack(spacing: 14) {
                        Image(systemName: "bolt.horizontal.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(palette.primary)
                        
                        VStack(alignment: .leading, spacing: 3) {
                            Text("2. Zero-Click App Swap (Optional)")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                            Text("Instant redirection via Apple Shortcuts Automation")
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
            
            Spacer()
            
            Button(action: onContinue) {
                Text(primaryButtonText)
                    .primaryButtonStyle()
            }
        }
        .padding(24)
        .background(palette.background.ignoresSafeArea())
        .alert("Screen Time Shield Disclosure", isPresented: $showDisclosureAlert) {
            Button("Authorize Screen Time") {
                Task {
                    await screenTimeManager.requestAuthorization()
                }
            }
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("MakeTheMost uses Apple's Screen Time API solely to shield your chosen distracting apps and websites during focus hours.\n\n• 100% of enforcement runs locally on your iPhone.\n• Never reads keystrokes, messages, or personal browsing history.")
        }
        .sheet(isPresented: $showShortcutsGuide) {
            ShortcutsSetupGuideView()
        }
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
                    Text("Please check your inbox (and spam folder) and tap the link to choose a new password.")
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
        guard !trimmed.isEmpty else {
            errorMsg = "Please enter your email address."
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
