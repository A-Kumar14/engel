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

    /// Signal color for dots and fills.
    var color: Color {
        switch self {
        case .green: return ThemeTokens.colors.green
        case .red: return ThemeTokens.colors.red
        }
    }

    /// Signal color for text, with enough contrast in both appearances.
    var inkColor: Color {
        switch self {
        case .green: return ThemeTokens.colors.greenInk
        case .red: return ThemeTokens.colors.redInk
        }
    }

    /// Short name, for tiles and labels.
    var name: String {
        switch self {
        case .green: return "Green"
        case .red: return "Red"
        }
    }

    var label: String {
        switch self {
        case .green: return "Green Globe"
        case .red: return "Red Globe"
        }
    }

    var hint: String {
        switch self {
        case .green: return "Energy \u{00B7} wins \u{00B7} aliveness"
        case .red: return "Friction \u{00B7} heaviness \u{00B7} stuck"
        }
    }

    var editorial: String {
        switch self {
        case .green: return "What held. What was worth the effort."
        case .red: return "What fell short. What cost you."
        }
    }
}
