import SwiftUI
import UIKit

enum ThemeTokens {
    static let colors = Colors()
    static let spacing = Spacing()
    static let radii = Radii()
}

// Engel is monochrome: system backgrounds and label colors carry the interface, and the
// accent is the label color. Green and red are signal colors only, for the two globes.
struct Colors {
    // ── Text (semantic, adapts to light / dark / increased contrast) ──
    let ink         = Color(.label)
    let inkDim      = Color(.secondaryLabel)
    let inkFaint    = Color(.tertiaryLabel)

    // ── Globe signals: dots and fills ──
    let green       = Color(.systemGreen)
    let red         = Color(.systemRed)

    // ── Globe signals as text: darker in light mode for contrast on white ──
    let greenInk    = Color(light: 0x14532D, dark: 0x7FDCA5)
    let redInk      = Color(light: 0x8B2519, dark: 0xE58A80)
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
