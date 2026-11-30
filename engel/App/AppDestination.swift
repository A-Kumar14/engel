//
//  AppDestination.swift
//  engel
//

import SwiftUI

// MARK: - Tabs

enum HomeTab: Hashable {
    case home
    case entries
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
