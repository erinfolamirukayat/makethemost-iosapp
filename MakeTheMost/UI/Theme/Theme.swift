import SwiftUI

/// Adaptive palette matching Android's Theme.kt (Dark Obsidian & Chime Crisp Light)
public struct MakeTheMostPalette {
    public let background: Color
    public let surface: Color
    public let card: Color
    public let border: Color
    public let primary: Color
    public let primaryGlow: Color
    public let warning: Color
    public let error: Color
    public let secondary: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let textMuted: Color
    public let isDark: Bool
    
    public let alertErrorBg: Color
    public let alertErrorText: Color
    public let alertErrorBorder: Color
    
    public let alertWarningBg: Color
    public let alertWarningText: Color
    public let alertWarningBorder: Color
    
    public let alertSuccessBg: Color
    public let alertSuccessText: Color
    public let alertSuccessBorder: Color
    
    public let buttonOnPrimary: Color
    public let chipBackground: Color
    public let chipBorder: Color
    public let chipText: Color
    
    public static let dark = MakeTheMostPalette(
        background: Color(hex: 0x090A0F),
        surface: Color(hex: 0x12151E),
        card: Color(hex: 0x191D2A),
        border: Color(hex: 0x282E42),
        primary: Color(hex: 0x10B981),
        primaryGlow: Color(hex: 0x059669),
        warning: Color(hex: 0xF59E0B),
        error: Color(hex: 0xEF4444),
        secondary: Color(hex: 0x6366F1),
        textPrimary: Color(hex: 0xFFFFFF),
        textSecondary: Color(hex: 0xCBD5E1),
        textMuted: Color(hex: 0x94A3B8),
        isDark: true,
        alertErrorBg: Color(hex: 0xEF4444).opacity(0.15),
        alertErrorText: Color(hex: 0xFFB4AB),
        alertErrorBorder: Color(hex: 0xEF4444).opacity(0.6),
        alertWarningBg: Color(hex: 0xF59E0B).opacity(0.15),
        alertWarningText: Color(hex: 0xFBBF24),
        alertWarningBorder: Color(hex: 0xF59E0B).opacity(0.45),
        alertSuccessBg: Color(hex: 0x10B981).opacity(0.15),
        alertSuccessText: Color(hex: 0x34D399),
        alertSuccessBorder: Color(hex: 0x10B981).opacity(0.45),
        buttonOnPrimary: Color(hex: 0x032218),
        chipBackground: Color(hex: 0x090A0F).opacity(0.6),
        chipBorder: Color(hex: 0x282E42),
        chipText: Color(hex: 0x94A3B8)
    )
    
    public static let light = MakeTheMostPalette(
        background: Color(hex: 0xFFFFFF),
        surface: Color(hex: 0xFFFFFF),
        card: Color(hex: 0xFFFFFF),
        border: Color(hex: 0xE2E8F0),
        primary: Color(hex: 0x059669),
        primaryGlow: Color(hex: 0x10B981),
        warning: Color(hex: 0xB45309),
        error: Color(hex: 0xDC2626),
        secondary: Color(hex: 0x4F46E5),
        textPrimary: Color(hex: 0x090D16),
        textSecondary: Color(hex: 0x1E293B),
        textMuted: Color(hex: 0x475569),
        isDark: false,
        alertErrorBg: Color(hex: 0xFEF2F2),
        alertErrorText: Color(hex: 0x991B1B),
        alertErrorBorder: Color(hex: 0xFECACA),
        alertWarningBg: Color(hex: 0xFEF3C7),
        alertWarningText: Color(hex: 0x78350F),
        alertWarningBorder: Color(hex: 0xF59E0B),
        alertSuccessBg: Color(hex: 0xECFDF5),
        alertSuccessText: Color(hex: 0x065F46),
        alertSuccessBorder: Color(hex: 0xA7F3D0),
        buttonOnPrimary: Color(hex: 0xFFFFFF),
        chipBackground: Color(hex: 0xF1F5F9),
        chipBorder: Color(hex: 0xCBD5E1),
        chipText: Color(hex: 0x090D16)
    )
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue: MakeTheMostPalette = .dark
}

public extension EnvironmentValues {
    var mtmPalette: MakeTheMostPalette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

/// Static convenience tokens for default dark colors & helpers
public enum Theme {
    public static let deepObsidian = Color(hex: 0x090A0F)
    public static let elevatedSlate = Color(hex: 0x12151E)
    public static let frostedCard = Color(hex: 0x191D2A)
    public static let subtleBorder = Color(hex: 0x282E42)
    public static let electricEmerald = Color(hex: 0x10B981)
    public static let emeraldGlow = Color(hex: 0x059669)
    public static let warmAmber = Color(hex: 0xF59E0B)
    public static let crimsonPulse = Color(hex: 0xEF4444)
    public static let royalIndigo = Color(hex: 0x6366F1)
    
    public static let textPrimary = Color(hex: 0xFFFFFF)
    public static let textSecondary = Color(hex: 0xCBD5E1)
    public static let textMuted = Color(hex: 0x94A3B8)
    
    public static let alertSuccessBg = Color(hex: 0x10B981).opacity(0.15)
    public static let alertSuccessText = Color(hex: 0x34D399)
    public static let alertWarningBg = Color(hex: 0xF59E0B).opacity(0.15)
    public static let alertWarningText = Color(hex: 0xFBBF24)
    
    public static func formatMinutes(_ minutesFromMidnight: Int) -> String {
        let totalH = minutesFromMidnight / 60
        let m = minutesFromMidnight % 60
        let isPm = totalH >= 12
        let displayH: Int
        if totalH == 0 {
            displayH = 12
        } else if totalH > 12 {
            displayH = totalH - 12
        } else {
            displayH = totalH
        }
        return String(format: "%d:%02d %@", displayH, m, isPm ? "PM" : "AM")
    }
}

extension Color {
    public init(hex: UInt32, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

public struct CardBackgroundModifier: ViewModifier {
    @Environment(\.mtmPalette) private var palette
    
    public func body(content: Content) -> some View {
        content
            .background(palette.card)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(palette.border, lineWidth: 1)
            )
            .shadow(color: palette.isDark ? .clear : Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

public struct PrimaryButtonModifier: ViewModifier {
    @Environment(\.mtmPalette) private var palette
    public var isEnabled: Bool = true
    
    public func body(content: Content) -> some View {
        content
            .font(.system(size: 16, weight: .heavy))
            .foregroundColor(isEnabled ? palette.buttonOnPrimary : palette.textMuted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(isEnabled ? palette.primary : palette.border)
            .cornerRadius(16)
    }
}

public struct OutlinedInputModifier: ViewModifier {
    @Environment(\.mtmPalette) private var palette
    
    public func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(palette.card)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(palette.border, lineWidth: 1.5)
            )
            .foregroundColor(palette.textPrimary)
    }
}

public extension View {
    func frostedCardStyle() -> some View {
        modifier(CardBackgroundModifier())
    }
    
    func primaryButtonStyle(isEnabled: Bool = true) -> some View {
        modifier(PrimaryButtonModifier(isEnabled: isEnabled))
    }
    
    func mtmOutlinedField() -> some View {
        modifier(OutlinedInputModifier())
    }
}
