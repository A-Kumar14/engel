//
//  GlobeTone.swift
//  engel
//

import SwiftUI

// MARK: - Globe tone (green / red only)

enum GlobeTone: String, Hashable {
    case green
    case red

    var storageKey: String { rawValue }

    var edge: Color {
        switch self {
        case .green: return ThemeTokens.colors.greenDeep
        case .red: return ThemeTokens.colors.redDeep
        }
    }

    var base: Color {
        switch self {
        case .green: return ThemeTokens.colors.green
        case .red: return ThemeTokens.colors.red
        }
    }

    var label: String {
        switch self {
        case .green: return "GREEN GLOBE"
        case .red: return "RED GLOBE"
        }
    }

    var hint: String {
        switch self {
        case .green: return "energy \u{00B7} wins \u{00B7} aliveness"
        case .red: return "friction \u{00B7} heaviness \u{00B7} stuck"
        }
    }

    var editorial: String {
        switch self {
        case .green: return "What held. What was worth the effort."
        case .red: return "What fell short. What cost you."
        }
    }
}
