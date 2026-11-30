//
//  GlassNavBar.swift
//  engel
//

import SwiftUI

/// Floating bottom bar: home / entries / capture-centre / ask.
struct GlassNavBar: View {
    @Environment(\.colorScheme) private var colorScheme

    @Binding var selectedTab: HomeTab
    @Binding var navigationPath: NavigationPath
    @Binding var globeFilter: GlobeType?
    @Binding var searchText: String

    var body: some View {
        HStack(spacing: 6) {
            regularNavButton(.home)
            regularNavButton(.entries)
            captureNavButton
            regularNavButton(.ask)
        }
        .padding(6)
        .background(
            Capsule()
                .fill(.ultraThinMaterial.opacity(0.88))
                .overlay(
                    Capsule()
                        .stroke(ThemeTokens.colors.line, lineWidth: 0.8)
                )
        )
        .shadow(color: ThemeTokens.colors.ink.opacity(0.08), radius: 18, y: 10)
    }

    private func regularNavButton(_ tab: HomeTab) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            switch tab {
            case .ask:
                // Ask is a navigation destination, never a content tab.
                navigationPath.append(AppDestination.askLedger)
            case .entries:
                if selectedTab == .entries {
                    globeFilter = nil
                    searchText = ""
                }
                selectedTab = .entries
            default:
                selectedTab = tab
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: tab.icon)
                    .font(.system(size: 16, weight: .semibold))

                if isSelected {
                    Text(tab.title)
                        .font(.system(size: 13, weight: .semibold))
                }
            }
            .foregroundStyle(isSelected ? navSelectedText : ThemeTokens.colors.ink.opacity(0.72))
            .padding(.horizontal, isSelected ? 14 : 12)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(isSelected ? navSelectedFill : .clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var captureNavButton: some View {
        Button {
            selectedTab = .capture
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(ThemeTokens.colors.bg)
                .frame(width: 52, height: 52)
                .background(
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [ThemeTokens.colors.greenGlow, ThemeTokens.colors.green],
                                center: UnitPoint(x: 0.35, y: 0.35),
                                startRadius: 2,
                                endRadius: 38
                            )
                        )
                )
                .shadow(color: ThemeTokens.colors.greenGlow.opacity(0.45), radius: 14, y: 4)
        }
        .buttonStyle(.plain)
    }

    private var navSelectedFill: Color {
        colorScheme == .dark ? ThemeTokens.colors.ink.opacity(0.12) : ThemeTokens.colors.ink.opacity(0.10)
    }

    private var navSelectedText: Color {
        ThemeTokens.colors.ink
    }
}
