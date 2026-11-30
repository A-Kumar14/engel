//
//  SoftPulsingDot.swift
//  engel
//

import SwiftUI

// MARK: - Soft pulsing dot (amber halo) — for the sort queue row

struct SoftPulsingDot: View {
    @State private var pulse: CGFloat = 0

    var body: some View {
        ZStack {
            Circle()
                .fill(ThemeTokens.colors.amber.opacity(0.5 * (1 - pulse)))
                .frame(width: 8, height: 8)
                .scaleEffect(1 + 2.5 * pulse)

            Circle()
                .fill(ThemeTokens.colors.amber)
                .frame(width: 8, height: 8)
        }
        .frame(width: 28, height: 28)
        .onAppear {
            withAnimation(.easeOut(duration: 2.2).repeatForever(autoreverses: false)) {
                pulse = 1
            }
        }
    }
}
