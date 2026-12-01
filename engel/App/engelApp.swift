//
//  engelApp.swift
//  engel
//
//  Created by Arssh Kumar on 4/21/26.
//

import SwiftUI
import SwiftData

@main
struct engelApp: App {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            Group {
                if !hasCompletedOnboarding {
                    OnboardingView {
                        withAnimation {
                            hasCompletedOnboarding = true
                        }
                    }
                } else {
                    ContentView()
                }
            }
            // Monochrome accent: prominent actions are black in light mode, white in dark.
            .tint(ThemeTokens.colors.ink)
        }
        .modelContainer(for: [SDEntry.self, SDInsight.self, LedgerConversation.self, LedgerTurn.self, LedgerMemory.self])
    }
}
