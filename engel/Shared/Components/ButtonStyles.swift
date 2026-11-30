//
//  ButtonStyles.swift
//  engel
//

import SwiftUI

// MARK: - Button styles

struct OptionGlassButtonStyle: ButtonStyle {
    let strokeColor: Color
    let shadowColor: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .opacity(0.4)
                    .overlay(
                        Rectangle()
                            .stroke(strokeColor, lineWidth: 0.5)
                    )
            )
            .clipShape(Capsule())
            .shadow(color: shadowColor, radius: 10, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

struct FilledCapsuleButtonStyle: ButtonStyle {
    let fillColor: Color
    let textColor: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(textColor)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(fillColor)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.85), value: configuration.isPressed)
    }
}
