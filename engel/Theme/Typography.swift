import SwiftUI

enum AppTypography {
    static let displayXL = display(size: ThemeTokens.typography.displayXL)
    static let displayLG = display(size: ThemeTokens.typography.displayLG)
    static let displayMD = display(size: ThemeTokens.typography.displayMD, weight: .light)
    static let displaySM = display(size: ThemeTokens.typography.displaySM, weight: .light)
    static let body = mono(size: ThemeTokens.typography.body)
    static let monoSM = mono(size: ThemeTokens.typography.monoSM)
    static let monoXS = mono(size: ThemeTokens.typography.monoXS)
    static let caption = mono(size: ThemeTokens.typography.caption, weight: .medium)

    static func display(size: CGFloat, weight: Font.Weight = .regular, italic: Bool = false) -> Font {
        let name: String
        switch (weight, italic) {
        case (.light, true):  name = "Fraunces72pt-LightItalic"
        case (.light, false): name = "Fraunces72pt-Light"
        case (_, true):       name = "Fraunces72pt-Italic"
        default:              name = "Fraunces72pt-Regular"
        }
        return Font.custom(name, size: size)
    }

    static func mono(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .light, .thin, .ultraLight: name = "JetBrainsMono-Light"
        case .medium, .semibold, .bold, .heavy, .black: name = "JetBrainsMono-Medium"
        default: name = "JetBrainsMono-Regular"
        }
        return Font.custom(name, size: size)
    }
}
