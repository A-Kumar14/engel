//
//  AppDestination.swift
//  engel
//

import SwiftUI

// MARK: - Tab enum

enum HomeTab: String, CaseIterable, Identifiable {
    case home
    case entries
    case capture   // visually the centre "+" — distinct from regular tabs
    case ask       // pushes AskLedger as a destination, not a content swap

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .capture: return "Write"
        case .entries: return "Entries"
        case .ask: return "Ask"
        }
    }

    var icon: String {
        switch self {
        case .home: return "circle.grid.2x2.fill"
        case .capture: return "plus"
        case .entries: return "tray.full"
        case .ask: return "text.bubble"
        }
    }
}

// MARK: - Navigation destinations

enum AppDestination: Hashable {
    case settings
    case sortVoice(TranscriptResponse)
    case sortText(fragment: String)
    case pointerCloud
    case globeDetail(GlobeTone)
    case constellation
    case askLedger
}
