//
//  StaticGlobe.swift
//  engel
//

import SwiftUI

// MARK: - Globe Card

struct GlobeCard: View {
    let tone: GlobeType
    let count: Int
    let title: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                StaticGlobeView(tone: tone, count: count)
                    .frame(width: 108, height: 108)

                VStack(spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(count)")
                            .font(AppTypography.display(size: 26, weight: .regular))
                            .foregroundStyle(ThemeTokens.colors.ink)
                        Text(count == 1 ? "entry" : "entries")
                            .font(AppTypography.mono(size: 13, weight: .regular))
                            .foregroundStyle(ThemeTokens.colors.inkDim.opacity(0.75))
                    }

                    Text(title.uppercased())
                        .font(AppTypography.mono(size: 11, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(tone == .green
                                         ? ThemeTokens.colors.greenDeep
                                         : ThemeTokens.colors.redDeep)

                }
            }
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(.secondarySystemBackground).opacity(0.4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(ThemeTokens.colors.line, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Static Globe View

struct StaticGlobeView: View {
    let tone: GlobeType
    let count: Int

    private var base: Color {
        tone == .green ? ThemeTokens.colors.green : ThemeTokens.colors.red
    }
    private var edge: Color {
        tone == .green ? ThemeTokens.colors.greenDeep : ThemeTokens.colors.redDeep
    }
    private var highlight: Color {
        tone == .green ? Color(hex: 0xBBF7D0) : Color(hex: 0xFECACA)
    }

    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        GlobeSphere(base: base, edge: edge, highlight: highlight, pulseScale: pulseScale)
            .onChange(of: count) {
                withAnimation(.easeOut(duration: 0.6)) { pulseScale = 1.04 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation(.easeOut(duration: 0.3)) { pulseScale = 1.0 }
                }
            }
    }
}

// MARK: - Globe Sphere (shared rendering)

private struct GlobeSphere: View {
    let base: Color
    let edge: Color
    let highlight: Color
    var pulseScale: CGFloat = 1.0

    @State private var rotationDegrees: Double = 0

    // 5 particles: (angle in radians, radius fraction, diameter, opacity)
    // Biased toward upper-left (negative angles)
    private let particles: [(angle: Double, radius: Double, size: CGFloat, opacity: Double)] = [
        (-1.2, 0.18, 2.5, 0.85),
        (-0.6, 0.28, 2.0, 0.70),
        (-1.8, 0.35, 1.5, 0.55),
        ( 0.4, 0.42, 1.5, 0.40),
        ( 1.6, 0.38, 1.0, 0.30),
    ]

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let radius = size * 0.5

            ZStack {
                // Outer halo
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [base.opacity(0.05), base.opacity(0.0)],
                            center: .center,
                            startRadius: radius * 0.96,
                            endRadius: radius * 1.24
                        )
                    )
                    .scaleEffect(1.3)

                // Main sphere gradient — 4 stops
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: highlight.opacity(0.95), location: 0.0),
                                .init(color: base, location: 0.25),
                                .init(color: edge, location: 0.65),
                                .init(color: Color.black, location: 1.0),
                            ],
                            center: UnitPoint(x: 0.35, y: 0.30),
                            startRadius: 1,
                            endRadius: radius * 0.78
                        )
                    )
                    .overlay(Circle().stroke(base.opacity(0.18), lineWidth: 0.5))

                // Specular highlight
                Ellipse()
                    .fill(Color.white.opacity(0.15))
                    .frame(width: size * 0.35, height: size * 0.25)
                    .blur(radius: size * 0.06)
                    .offset(x: -size * 0.14, y: -size * 0.18)

                // Rotating particle layer
                ZStack {
                    ForEach(0..<particles.count, id: \.self) { i in
                        let p = particles[i]
                        Circle()
                            .fill(Color.white.opacity(p.opacity))
                            .frame(width: p.size, height: p.size)
                            .offset(
                                x: cos(p.angle) * radius * p.radius,
                                y: sin(p.angle) * radius * p.radius
                            )
                    }
                }
                .rotationEffect(.degrees(rotationDegrees))
            }
            .scaleEffect(pulseScale)
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .onAppear {
            withAnimation(.linear(duration: 70).repeatForever(autoreverses: false)) {
                rotationDegrees = 360
            }
        }
    }
}
