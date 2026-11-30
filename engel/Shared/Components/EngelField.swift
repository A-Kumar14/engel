//
//  EngelField.swift
//  engel
//
//  A breathing field of light — the redesign's replacement for the 3D globe.
//  Pure SwiftUI: stacked blurred radial gradients + animated motes.
//  No Metal, no Canvas projection, no rim light.
//

import SwiftUI

enum EngelFieldTone {
    case green
    case red

    fileprivate var breathDuration: Double {
        switch self {
        case .green: return 6.5    // rises and expands
        case .red:   return 10.0   // settles and contracts
        }
    }

    fileprivate var fieldScaleRange: ClosedRange<Double> {
        switch self {
        case .green: return 0.90 ... 1.08
        case .red:   return 0.97 ... 1.03
        }
    }

    fileprivate var coreScaleRange: ClosedRange<Double> {
        switch self {
        case .green: return 0.85 ... 1.06
        case .red:   return 0.93 ... 1.02
        }
    }

    fileprivate var glowGradient: RadialGradient {
        switch self {
        case .green:
            return RadialGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.47, green: 0.93, blue: 0.67, opacity: 0.95), location: 0.0),
                    .init(color: Color(red: 0.31, green: 0.82, blue: 0.54, opacity: 0.50), location: 0.32),
                    .init(color: Color(red: 0.18, green: 0.62, blue: 0.35, opacity: 0.15), location: 0.56),
                    .init(color: Color.clear, location: 0.72),
                ]),
                center: UnitPoint(x: 0.5, y: 0.46),
                startRadius: 0,
                endRadius: 110
            )
        case .red:
            return RadialGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.91, green: 0.47, blue: 0.42, opacity: 0.85), location: 0.0),
                    .init(color: Color(red: 0.88, green: 0.35, blue: 0.29, opacity: 0.45), location: 0.30),
                    .init(color: Color(red: 0.47, green: 0.12, blue: 0.09, opacity: 0.18), location: 0.56),
                    .init(color: Color.clear, location: 0.70),
                ]),
                center: UnitPoint(x: 0.5, y: 0.52),
                startRadius: 0,
                endRadius: 100
            )
        }
    }

    fileprivate var coreGradient: RadialGradient {
        switch self {
        case .green:
            return RadialGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 0.84, green: 1.0, blue: 0.91, opacity: 0.95), location: 0.0),
                    .init(color: Color(red: 0.47, green: 0.93, blue: 0.67, opacity: 0.40), location: 0.55),
                    .init(color: Color.clear, location: 0.76),
                ]),
                center: .center,
                startRadius: 0,
                endRadius: 40
            )
        case .red:
            return RadialGradient(
                gradient: Gradient(stops: [
                    .init(color: Color(red: 1.0, green: 0.82, blue: 0.78, opacity: 0.70), location: 0.0),
                    .init(color: Color(red: 0.91, green: 0.47, blue: 0.42, opacity: 0.32), location: 0.55),
                    .init(color: Color.clear, location: 0.78),
                ]),
                center: .center,
                startRadius: 0,
                endRadius: 32
            )
        }
    }

    fileprivate var moteColor: Color {
        switch self {
        case .green: return Color(red: 0.59, green: 0.94, blue: 0.75, opacity: 0.90)
        case .red:   return Color(red: 0.94, green: 0.63, blue: 0.59, opacity: 0.80)
        }
    }

    fileprivate var moteGlowColor: Color {
        switch self {
        case .green: return Color(red: 0.47, green: 0.93, blue: 0.67, opacity: 0.85)
        case .red:   return Color(red: 0.91, green: 0.47, blue: 0.42, opacity: 0.60)
        }
    }
}

struct EngelField: View {
    let tone: EngelFieldTone
    /// 0.0 = motionless (Quiet), 1.0 = full breathing animation (Alive).
    var liveliness: Double = 1.0
    /// Optional intensity multiplier on field scale, e.g. for a green-heavy week.
    var intensity: Double = 1.0
    /// Total view size in points; the gradients are tuned for ~160-220pt diameters.
    var size: CGFloat = 180

    @State private var animatingField = false
    @State private var animatingCore = false

    var body: some View {
        ZStack {
            // Outer breathing glow
            Circle()
                .fill(tone.glowGradient)
                .frame(width: size * 0.9, height: size * 0.9)
                .blur(radius: 14)
                .scaleEffect(animatingField ? tone.fieldScaleRange.upperBound : tone.fieldScaleRange.lowerBound)

            // Inner bright core
            Circle()
                .fill(tone.coreGradient)
                .frame(width: size * 0.4, height: size * 0.4)
                .blur(radius: 7)
                .scaleEffect(animatingCore ? tone.coreScaleRange.upperBound : tone.coreScaleRange.lowerBound)

            // Motes — rising for green, settling for red
            ForEach(0 ..< 5, id: \.self) { i in
                Mote(tone: tone, index: i, fieldSize: size, liveliness: liveliness)
            }
        }
        .frame(width: size, height: size)
        .compositingGroup()
        .scaleEffect(intensity)
        .onAppear { startBreathing() }
        .onChange(of: liveliness) { _, _ in restartBreathing() }
    }

    private func startBreathing() {
        guard liveliness > 0 else {
            animatingField = false
            animatingCore = false
            return
        }
        let duration = tone.breathDuration / max(liveliness, 0.01)
        withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
            animatingField = true
        }
        withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
            animatingCore = true
        }
    }

    private func restartBreathing() {
        animatingField = false
        animatingCore = false
        DispatchQueue.main.async { startBreathing() }
    }
}

// MARK: - Mote (rising / settling)

private struct Mote: View {
    let tone: EngelFieldTone
    let index: Int
    let fieldSize: CGFloat
    let liveliness: Double

    @State private var animating = false

    private static let greenOrigins: [(xPct: Double, yPct: Double)] = [
        (0.42, 0.78), (0.55, 0.85), (0.48, 0.72), (0.60, 0.90), (0.38, 0.82),
    ]
    private static let redOrigins: [(xPct: Double, yPct: Double)] = [
        (0.46, 0.30), (0.54, 0.26), (0.50, 0.34), (0.45, 0.22), (0.55, 0.32),
    ]
    private static let cycleDurations: [Double] = [5.2, 6.1, 4.6, 6.8, 5.7]
    private static let phaseOffsets: [Double] = [0.0, 1.1, 2.3, 0.6, 3.1]

    var body: some View {
        let origins = tone == .green ? Self.greenOrigins : Self.redOrigins
        let origin = origins[index % origins.count]
        let cycle = Self.cycleDurations[index % Self.cycleDurations.count]
        let delay = Self.phaseOffsets[index % Self.phaseOffsets.count]
        let isRising = tone == .green

        let baseX = (origin.xPct - 0.5) * fieldSize
        let baseY = (origin.yPct - 0.5) * fieldSize
        let travel: CGFloat = isRising ? -fieldSize * 0.55 : fieldSize * 0.40

        Circle()
            .fill(tone.moteColor)
            .frame(width: 3, height: 3)
            .shadow(color: tone.moteGlowColor, radius: 3)
            .offset(x: baseX, y: baseY + (animating ? travel : 0))
            .opacity(animating ? 0 : 0.9)
            .onAppear {
                guard liveliness > 0 else { return }
                let duration = cycle / max(liveliness, 0.01)
                withAnimation(
                    .easeInOut(duration: duration)
                        .repeatForever(autoreverses: false)
                        .delay(delay)
                ) {
                    animating = true
                }
            }
    }
}

#Preview("Side by side") {
    HStack(spacing: 24) {
        EngelField(tone: .green, size: 160)
        EngelField(tone: .red, size: 160)
    }
    .padding(40)
    .background(Color(hex: 0x0C0C0E))
}
