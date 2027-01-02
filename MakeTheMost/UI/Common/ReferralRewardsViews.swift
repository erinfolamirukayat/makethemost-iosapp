import SwiftUI
import UIKit

/// Founding Ambassador pill badge shown on Profile header once 5 validated referrals are reached.
/// Keeps MakeTheMost's signature emerald palette unchanged across Light and Dark modes (never brown/orange).
public struct FoundingAmbassadorProfileBadge: View {
    @Environment(\.mtmPalette) private var palette
    public let onClick: () -> Void
    
    public init(onClick: @escaping () -> Void = {}) {
        self.onClick = onClick
    }
    
    public var body: some View {
        Button(action: onClick) {
            Text("🏅 Founding Ambassador • Lifetime Pro")
                .font(.system(size: 12, weight: .heavy))
                .foregroundColor(palette.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(palette.alertSuccessBg)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(palette.primary, lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
    }
}

/// Full, spacious `Rewards` Tab Screen (Upgrade 9) with consistent Emerald Light & Dark Mode contrast.
public struct RewardsTabView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    
    @State private var showApplyCodeField: Bool = false
    @State private var friendCodeInput: String = ""
    @State private var applyStatusMsg: String? = nil
    @State private var applyIsError: Bool = false
    @State private var isApplying: Bool = false
    
    public init() {}
    
    private var status: ReferralStatus {
        appState.referralStatus
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // 1. Hero Founding Member Reward Card
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 5) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.primary)
                    Text(status.hasAmbassadorBadge ? "FOUNDING AMBASSADOR UNLOCKED" : "LIMITED FOUNDING MEMBER LOCK-IN")
                        .font(.system(size: 10.5, weight: .heavy))
                        .foregroundColor(palette.primary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(palette.alertSuccessBg)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(palette.primary.opacity(0.5), lineWidth: 1)
                )
                
                Text(status.hasAmbassadorBadge ? "$0 Lifetime Pro Locked In!" : "Invite 5 Friends → Get Free Lifetime Pro")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text(
                    status.hasAmbassadorBadge
                        ? "You've earned the Founding Ambassador Badge on your Profile and locked in $0 Lifetime Pro — including upcoming Accountability Partner Lock-In, Cross-Device Sync & Parental Controls."
                        : "Earn the Founding Ambassador Badge on your Profile and lock in $0 Lifetime Pro before paid plans launch — including upcoming Accountability Partner Lock-In, Cross-Device Sync & Parental Controls."
                )
                .font(.system(size: 13))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(3)
                
                ReferralProgressTrackerRow(status: status)
                    .padding(.top, 4)
                
                if status.hasAmbassadorBadge {
                    Button(action: shareAmbassadorMilestoneCard) {
                        Text("🏅 Share Founding Ambassador Badge")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundColor(palette.primary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(palette.alertSuccessBg.opacity(0.55))
                            .cornerRadius(14)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(palette.primary, lineWidth: 1.3)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
            .padding(18)
            .frostedCardStyle()
            
            // 2. Personal Invite Code & Share Actions Card
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Share Your Invite Link")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("A referral validates automatically once your friend signs up on their phone and runs their first focus schedule.")
                        .font(.system(size: 12.5))
                        .foregroundColor(palette.textMuted)
                        .lineSpacing(2)
                }
                
                if !status.referralCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button(action: {
                        UIPasteboard.general.string = status.referralCode
                        appState.showToast("Copied invite code \(status.referralCode)")
                    }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("YOUR PERSONAL CODE")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundColor(palette.textMuted)
                                Text(status.referralCode)
                                    .font(.system(size: 19, weight: .black))
                                    .foregroundColor(palette.textPrimary)
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 5) {
                                Image(systemName: "doc.on.doc.fill")
                                    .font(.system(size: 13))
                                Text("Copy")
                                    .font(.system(size: 12.5, weight: .heavy))
                            }
                            .foregroundColor(palette.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(palette.primary.opacity(0.14))
                            .cornerRadius(10)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .background(palette.isDark ? Color(hex: 0x0E131F) : palette.chipBackground)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(palette.chipBorder, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
                
                Button(action: shareInviteLink) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .bold))
                        Text("Invite Friends")
                            .font(.system(size: 14.5, weight: .heavy))
                    }
                    .foregroundColor(palette.buttonOnPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(palette.primary)
                    .cornerRadius(14)
                }
                .buttonStyle(.plain)
            }
            .padding(18)
            .frostedCardStyle()
            
            // 3. Apply a Friend's Referral Code (Only during 48h new-account grace window)
            if status.canApplyReferralCode && (status.appliedReferralCode ?? "").isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    if !showApplyCodeField {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.18)) { showApplyCodeField = true }
                        }) {
                            HStack {
                                Text("Invited by a friend?")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(palette.textPrimary)
                                Spacer()
                                Text("Enter referral code →")
                                    .font(.system(size: 13, weight: .heavy))
                                    .foregroundColor(palette.primary)
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("Enter Friend's Referral Code")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                        
                        HStack(spacing: 8) {
                            TextField("e.g. DAVID-7K9P", text: $friendCodeInput)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.characters)
                                .mtmOutlinedField()
                                .onChange(of: friendCodeInput) { newVal in
                                    let up = newVal.uppercased()
                                    if up != newVal { friendCodeInput = up }
                                    applyStatusMsg = nil
                                }
                            
                            Button(action: submitFriendCode) {
                                Text(isApplying ? "..." : "Apply")
                                    .font(.system(size: 14, weight: .heavy))
                                    .foregroundColor(palette.buttonOnPrimary)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 15)
                                    .background(palette.primary)
                                    .cornerRadius(12)
                            }
                            .disabled(isApplying)
                            .buttonStyle(.plain)
                        }
                    }
                    
                    if let msg = applyStatusMsg {
                        Text(msg)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(applyIsError ? palette.error : palette.primary)
                    }
                }
                .padding(16)
                .frostedCardStyle()
            }
        }
        .onAppear {
            appState.refreshReferralStatus()
        }
    }
    
    private func submitFriendCode() {
        let clean = ReferralHelper.normalizeReferralCode(friendCodeInput)
        guard !clean.isEmpty else {
            applyIsError = true
            applyStatusMsg = "Please enter a valid code."
            return
        }
        isApplying = true
        Task {
            let result = await appState.applyFriendReferralCode(clean)
            await MainActor.run {
                isApplying = false
                switch result {
                case .success(let msg):
                    applyIsError = false
                    applyStatusMsg = msg
                    showApplyCodeField = false
                case .failure(let err):
                    applyIsError = true
                    applyStatusMsg = err.localizedDescription
                }
            }
        }
    }
    
    private func shareInviteLink() {
        let message = ReferralHelper.buildShareInviteMessage(status.referralCode)
        ShareSheetPresenter.present(items: [message])
    }
    
    private func shareAmbassadorMilestoneCard() {
        let caption = ReferralHelper.buildShareBadgeAchievementMessage(
            referralCode: status.referralCode,
            validatedCount: status.validatedCount
        )
        if let image = MilestoneCardImageRenderer.render(
            userName: appState.userAccount?.fullName,
            status: status
        ) {
            ShareSheetPresenter.present(items: [image, caption])
        } else {
            ShareSheetPresenter.present(items: [caption])
        }
    }
}

private struct ReferralProgressTrackerRow: View {
    @Environment(\.mtmPalette) private var palette
    let status: ReferralStatus
    
    var body: some View {
        let pendingText = palette.isDark ? Color(hex: 0xFBBF24) : Color(hex: 0x92400E)
        let pendingBorder = palette.isDark ? Color(hex: 0xF59E0B) : Color(hex: 0xD97706)
        let pendingBg = palette.isDark ? Color(hex: 0xF59E0B).opacity(0.14) : Color(hex: 0xFFFBEB)
        
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(status.validatedCount) of \(status.targetCount) Validated Referrals")
                    .font(.system(size: 13.5, weight: .heavy))
                    .foregroundColor(palette.primary)
                
                Spacer()
                
                Text(status.hasAmbassadorBadge ? "Badge Earned ✓" : "\(status.remainingForBadge) left")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(status.hasAmbassadorBadge ? palette.primary : palette.textMuted)
            }
            
            // All 5 validated checkmarks & borders stay in signature Emerald Green (never brown/orange)
            HStack(spacing: 8) {
                ForEach(1...max(1, status.targetCount), id: \.self) { step in
                    let isValidated = step <= status.validatedCount
                    let isPendingSlot = !isValidated && step <= (status.validatedCount + status.pendingCount)
                    
                    ZStack {
                        Capsule()
                            .fill(
                                isValidated
                                    ? palette.alertSuccessBg
                                    : (isPendingSlot ? pendingBg : palette.chipBackground)
                            )
                            .frame(height: 32)
                            .overlay(
                                Capsule().stroke(
                                    isValidated
                                        ? palette.primary
                                        : (isPendingSlot ? pendingBorder.opacity(0.6) : palette.chipBorder),
                                    lineWidth: 1.5
                                )
                            )
                        
                        if isValidated {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .black))
                                .foregroundColor(palette.primary)
                        } else {
                            Text(isPendingSlot ? "⏳" : "\(step)")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundColor(isPendingSlot ? pendingText : palette.textMuted)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            
            if status.pendingCount > 0 {
                Text("+ \(status.pendingCount) Pending — validates once your friend runs their 1st focus schedule.")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.warning)
                    .lineSpacing(2)
            }
        }
    }
}

/// Renders a high-resolution `1080×1920` (`9:16` Story / WhatsApp Status) Founding Ambassador Milestone Card PNG
/// matching Android `ReferralAndBadgeComponents.kt` 1:1.
public enum MilestoneCardImageRenderer {
    public static func render(userName: String?, status: ReferralStatus) -> UIImage? {
        let size = CGSize(width: 1080, height: 1920)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        
        let emerald = UIColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 1.0) // #10B981
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        
        return renderer.image { ctx in
            let cg = ctx.cgContext
            
            // 1. Vertical dark gradient background (#07090E -> #101626 -> #080B12)
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            let colors = [
                UIColor(red: 0.027, green: 0.035, blue: 0.055, alpha: 1.0).cgColor,
                UIColor(red: 0.063, green: 0.086, blue: 0.149, alpha: 1.0).cgColor,
                UIColor(red: 0.031, green: 0.043, blue: 0.071, alpha: 1.0).cgColor
            ] as CFArray
            if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 0.5, 1.0]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            
            // 2. Center Frosted Card (#121826) with 5pt Emerald Stroke
            let cardRect = CGRect(x: 84, y: 260, width: size.width - 168, height: size.height - 520)
            let cardPath = UIBezierPath(roundedRect: cardRect, cornerRadius: 56)
            UIColor(red: 0.071, green: 0.094, blue: 0.149, alpha: 1.0).setFill()
            cardPath.fill()
            emerald.setStroke()
            cardPath.lineWidth = 5
            cardPath.stroke()
            
            // 3. Top Emerald Emblem Circle
            let circleRect = CGRect(x: size.width / 2 - 82, y: 450 - 82, width: 164, height: 164)
            let circlePath = UIBezierPath(ovalIn: circleRect)
            emerald.withAlphaComponent(0.15).setFill()
            circlePath.fill()
            emerald.setStroke()
            circlePath.lineWidth = 4
            circlePath.stroke()
            
            func drawCentered(_ text: String, y: CGFloat, font: UIFont, color: UIColor) {
                let para = NSMutableParagraphStyle()
                para.alignment = .center
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color,
                    .paragraphStyle: para
                ]
                let rect = CGRect(x: 110, y: y, width: size.width - 220, height: font.lineHeight + 12)
                (text as NSString).draw(in: rect, withAttributes: attrs)
            }
            
            drawCentered("★", y: 410, font: .systemFont(ofSize: 68, weight: .bold), color: emerald)
            drawCentered("MAKETHEMOST • MILESTONE UNLOCKED", y: 572, font: .systemFont(ofSize: 28, weight: .heavy), color: emerald)
            drawCentered("FOUNDING", y: 650, font: .systemFont(ofSize: 62, weight: .black), color: .white)
            drawCentered("AMBASSADOR", y: 725, font: .systemFont(ofSize: 62, weight: .black), color: .white)
            
            let firstWord = (userName ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .split(whereSeparator: { $0.isWhitespace })
                .first
                .map(String.init)
            let count = max(ReferralHelper.referralsRequiredForBadge, status.validatedCount)
            let achievementLine = (firstWord?.isEmpty == false)
                ? "\(firstWord!) helped \(count)+ friends reclaim their focus"
                : "Helped \(count)+ friends reclaim their focus"
            drawCentered(
                achievementLine,
                y: 835,
                font: .systemFont(ofSize: 34, weight: .medium),
                color: UIColor(red: 0.796, green: 0.835, blue: 0.882, alpha: 1.0)
            )
            
            // 4. Lifetime Pro Achievement Pill Box
            let proRect = CGRect(x: 154, y: 965, width: size.width - 308, height: 205)
            let proPath = UIBezierPath(roundedRect: proRect, cornerRadius: 36)
            UIColor(red: 0.039, green: 0.075, blue: 0.102, alpha: 1.0).setFill()
            proPath.fill()
            emerald.setStroke()
            proPath.lineWidth = 3
            proPath.stroke()
            
            drawCentered("BADGE REWARD UNLOCKED", y: 1012, font: .systemFont(ofSize: 28, weight: .heavy), color: emerald)
            drawCentered("LIFETIME PRO MEMBER", y: 1078, font: .systemFont(ofSize: 44, weight: .black), color: .white)
            
            drawCentered(
                "Trading doomscrolling for purposeful habits.",
                y: 1265,
                font: .systemFont(ofSize: 34, weight: .regular),
                color: UIColor(red: 0.886, green: 0.910, blue: 0.941, alpha: 1.0)
            )
            
            let codeToDraw = status.referralCode.isEmpty ? "MAKETHEMOST" : status.referralCode
            drawCentered(
                "Join free • Code: \(codeToDraw)",
                y: 1425,
                font: .systemFont(ofSize: 32, weight: .bold),
                color: emerald
            )
            drawCentered(
                "MakeTheMost App",
                y: 1515,
                font: .systemFont(ofSize: 28, weight: .medium),
                color: UIColor(red: 0.580, green: 0.639, blue: 0.722, alpha: 1.0)
            )
        }
    }
}

public enum ShareSheetPresenter {
    public static func present(items: [Any]) {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) ??
            UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first,
              let rootVC = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController ?? scene.windows.first?.rootViewController else {
            return
        }
        var topVC = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        let activityVC = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let pop = activityVC.popoverPresentationController {
            pop.sourceView = topVC.view
            pop.sourceRect = CGRect(x: topVC.view.bounds.midX, y: topVC.view.bounds.midY, width: 1, height: 1)
            pop.permittedArrowDirections = []
        }
        topVC.present(activityVC, animated: true)
    }
}
