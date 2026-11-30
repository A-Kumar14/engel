import SwiftUI
import UIKit

enum ThemeTokens {
    static let colors = Colors()
    static let spacing = Spacing()
    static let radii = Radii()
    static let typography = Typography()
}

// Adaptive palette — warm cream in light, near-black room in dark.
// The dark palette is the design's source of truth per the redesign brief;
// the light palette mirrors it in sepia/cream warmth so the journal still
// feels paper-like for users who prefer it.
struct Colors {
    // ── Surfaces ──
    let bg          = Color(light: 0xFAF6EE, dark: 0x0C0C0E)  // page background
    let bgDeep      = Color(light: 0xEFE9DC, dark: 0x060607)  // Write / Voice surface
    let bgElevated  = Color(light: 0xF1ECE0, dark: 0x161619)  // raised cards
    let bgCard      = Color(light: 0xF1ECE0, dark: 0x161619)

    // ── Ink (text) ──
    let ink         = Color(light: 0x1C1612, dark: 0xECE7DD)
    let inkDim      = Color(light: 0x1C1612, dark: 0xECE7DD).opacity(0.56)
    let inkFaint    = Color(light: 0x1C1612, dark: 0xECE7DD).opacity(0.32)

    // ── Hairlines ──
    let line        = Color(light: 0x1C1612, dark: 0xECE7DD).opacity(0.11)
    let lineSoft    = Color(light: 0x1C1612, dark: 0xECE7DD).opacity(0.06)

    // ── Greens — base / glow / ink (text accent) ──
    // Field colors stay identical across modes so the metaphor holds; the text-
    // accent variant inverts so it reads on whichever surface is current.
    let green       = Color(hex: 0x2D9E5A)
    let greenGlow   = Color(hex: 0x4FD089)
    let greenInk    = Color(light: 0x14532D, dark: 0x7FDCA5)
    // Legacy alias kept for existing call sites.
    let greenDeep   = Color(light: 0x14532D, dark: 0x7FDCA5)

    // ── Reds — base / glow / ink (text accent) ──
    let red         = Color(hex: 0xC0392B)
    let redGlow     = Color(hex: 0xE0584A)
    let redInk      = Color(light: 0x8B2519, dark: 0xE58A80)
    let redDeep     = Color(light: 0x8B2519, dark: 0xE58A80)

    // ── Mixed / unsorted / soft notification dot ──
    let amber       = Color(light: 0x8B6B2A, dark: 0xC7A86A)
}

struct Spacing {
    let x1: CGFloat = 4
    let x2: CGFloat = 8
    let x3: CGFloat = 12
    let x4: CGFloat = 16
    let x5: CGFloat = 20
    let x6: CGFloat = 24
    let x8: CGFloat = 32
    let x10: CGFloat = 40
    let x12: CGFloat = 48
    let x16: CGFloat = 64
    let x20: CGFloat = 80
    let x30: CGFloat = 120
}

struct Radii {
    let small: CGFloat = 12
    let medium: CGFloat = 16
    let large: CGFloat = 20
}

struct Typography {
    let displayXL: CGFloat = 34
    let displayLG: CGFloat = 28
    let displayMD: CGFloat = 22
    let displaySM: CGFloat = 18
    let body: CGFloat = 15
    let monoSM: CGFloat = 13
    let monoXS: CGFloat = 11
    let caption: CGFloat = 10
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    init(light: UInt32, dark: UInt32) {
        // UIKit resolves dynamic colors on SwiftUI's async render thread. @Sendable keeps the
        // provider nonisolated; under default MainActor isolation it would trap off the main thread.
        self.init(UIColor { @Sendable traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}
