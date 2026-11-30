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
    @AppStorage("usesSystemAppearance") private var usesSystemAppearance = true
    @AppStorage("prefersDarkMode") private var prefersDarkMode = true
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
                        .tint(ThemeTokens.colors.ink)
                }
            }
            .preferredColorScheme(preferredColorScheme)
        }
        .modelContainer(for: [SDEntry.self, SDInsight.self])
    }

    private var preferredColorScheme: ColorScheme? {
        if usesSystemAppearance { return nil }
        return prefersDarkMode ? .dark : .light
    }
}
