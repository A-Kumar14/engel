//
//  GlobeDetailView.swift
//  engel
//

import SwiftUI
import SwiftData

struct GlobeDetailView: View {
    let tone: GlobeTone
    @Binding var navigationPath: NavigationPath
    let onSelect: (SDEntry) -> Void

    @Query private var entries: [SDEntry]

    init(
        tone: GlobeTone,
        navigationPath: Binding<NavigationPath>,
        onSelect: @escaping (SDEntry) -> Void
    ) {
        self.tone = tone
        self._navigationPath = navigationPath
        self.onSelect = onSelect
        let key = tone.storageKey
        _entries = Query(
            filter: #Predicate<SDEntry> { entry in entry.globe == key },
            sort: \SDEntry.createdAt,
            order: .reverse
        )
    }

    // MARK: - Computed

    private var allTags: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for entry in entries {
            for tag in entry.pointers {
                if seen.insert(tag).inserted {
                    result.append(tag)
                }
            }
        }
        return result
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    topBar
                    heroBlock
                    editorialLead
                    if entries.isEmpty {
                        emptyState
                    } else {
                        recurringTagsSection
                        fragmentsSection
                    }
                    footerNote
                }
                .padding(.bottom, 48)
            }
        }
        .navigationBarHidden(true)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 12) {
            // Back button
            Button {
                navigationPath.removeLast()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(ThemeTokens.colors.ink)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Circle()
                            .stroke(.primary.opacity(0.12), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            // Title block
            VStack(alignment: .leading, spacing: 2) {
                Text(tone.label)
                    .font(AppTypography.mono(size: 10, weight: .semibold))
                    .tracking(1)
                    .textCase(.uppercase)
                    .foregroundStyle(tone.base)

                Text(tone.hint)
                    .font(AppTypography.mono(size: 11, weight: .regular))
                    .foregroundStyle(ThemeTokens.colors.inkDim)
            }

            Spacer()
        }
        .padding(.top, 66)
        .padding(.horizontal, 18)
        .padding(.bottom, 12)
    }

    // MARK: - Hero Block

    private var heroBlock: some View {
        VStack(spacing: 0) {
            GlobeView(tone: tone, size: 180, entryCount: entries.count, pulse: true)
                .frame(width: 180, height: 180)

            Spacer().frame(height: 24)

            Text("\(entries.count)")
                .font(AppTypography.display(size: 42, weight: .light))
                .foregroundStyle(ThemeTokens.colors.ink)

            Text("\(entries.count == 1 ? "fragment" : "fragments") \u{00B7} this week")
                .font(AppTypography.mono(size: 12, weight: .regular))
                .tracking(0.4)
                .foregroundStyle(ThemeTokens.colors.inkDim)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 18)
        .padding(.bottom, 24)
    }

    // MARK: - Editorial Lead

    private var editorialLead: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(.primary.opacity(0.06))
                .frame(height: 1)

            Text(tone.editorial)
                .font(AppTypography.display(size: 20, weight: .light, italic: true))
                .foregroundStyle(ThemeTokens.colors.inkDim)
                .lineSpacing(20 * 0.4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
                .padding(.vertical, 16)

            Rectangle()
                .fill(.primary.opacity(0.06))
                .frame(height: 1)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 18)
    }

    // MARK: - Recurring Tags

    private var recurringTagsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("RECURRING TAGS")
                .font(AppTypography.mono(size: 10, weight: .regular))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(ThemeTokens.colors.inkDim)

            if allTags.isEmpty {
                Text("No tags yet")
                    .font(AppTypography.mono(size: 11, weight: .regular))
                    .foregroundStyle(ThemeTokens.colors.inkDim)
            } else {
                WrappingHStack(spacing: 6) {
                    ForEach(allTags, id: \.self) { tag in
                        Text("#\(tag)")
                            .font(AppTypography.mono(size: 11, weight: .regular))
                            .foregroundStyle(ThemeTokens.colors.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(Color(.secondarySystemBackground))
                                    .overlay(
                                        Capsule()
                                            .stroke(.primary.opacity(0.10), lineWidth: 1)
                                    )
                            )
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 24)
    }

    // MARK: - Fragments List

    private var fragmentsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("FRAGMENTS")
                .font(AppTypography.mono(size: 10, weight: .regular))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(ThemeTokens.colors.inkDim)
                .padding(.horizontal, 18)

            LazyVStack(spacing: 10) {
                ForEach(entries) { entry in
                    Button {
                        onSelect(entry)
                    } label: {
                        fragmentCard(entry: entry)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
        }
    }

    private func fragmentCard(entry: SDEntry) -> some View {
        HStack(spacing: 0) {
            // Accent bar
            RoundedRectangle(cornerRadius: 1)
                .fill(tone.base)
                .frame(width: 2)
                .padding(.vertical, 14)

            VStack(alignment: .leading, spacing: 0) {
                Text(relativeDate(entry.createdAt))
                    .font(AppTypography.mono(size: 10, weight: .regular))
                    .tracking(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(ThemeTokens.colors.inkDim)

                Spacer().frame(height: 8)

                Text(entry.content)
                    .font(AppTypography.mono(size: 14, weight: .regular))
                    .foregroundStyle(ThemeTokens.colors.ink)
                    .lineSpacing(14 * 0.55)
                    .lineLimit(6)

                if !entry.pointers.isEmpty {
                    Spacer().frame(height: 10)

                    WrappingHStack(spacing: 6) {
                        ForEach(entry.pointers, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(AppTypography.mono(size: 10, weight: .regular))
                                .foregroundStyle(ThemeTokens.colors.inkDim)
                        }
                    }
                }
            }
            .padding(.leading, 12)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.primary.opacity(0.10), lineWidth: 1)
                )
        )
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 14) {
            Text("NOTHING HERE YET")
                .font(AppTypography.mono(size: 10, weight: .regular))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(ThemeTokens.colors.inkDim)

            Text("Nothing on your mind in this space \u{2014} and that\u{2019}s fine.")
                .font(AppTypography.display(size: 16, italic: true))
                .foregroundStyle(ThemeTokens.colors.inkDim)
                .multilineTextAlignment(.center)

            Button {
                navigationPath.append(AppDestination.sortText(fragment: ""))
            } label: {
                Text("Write a fragment")
                    .font(AppTypography.mono(size: 12, weight: .semibold))
                    .tracking(0.4)
                    .foregroundStyle(ThemeTokens.colors.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .padding(.horizontal, 16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(.primary.opacity(0.10), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 18)
        .padding(.vertical, 40)
    }

    // MARK: - Footer

    private var footerNote: some View {
        VStack(spacing: 6) {
            Text("Every fragment stays yours.")
                .font(AppTypography.display(size: 13, italic: true))
                .foregroundStyle(ThemeTokens.colors.inkDim)
                .lineSpacing(13 * 0.5)

            ShareLink(item: exportText, preview: SharePreview("\(tone.label) Globe Export")) {
                Text("EXPORT \u{00B7} ONE TAP")
                    .font(AppTypography.mono(size: 10, weight: .regular))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(ThemeTokens.colors.inkFaint)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 28)
        .padding(.horizontal, 18)
    }

    private var exportText: String {
        var lines = [
            "# Engel Export \u{2014} \(tone.label) Globe",
            "",
            "Exported: \(Date().formatted())",
            "Total entries: \(entries.count)",
            ""
        ]

        for entry in entries {
            lines.append("- **\(entry.createdAt.formatted(date: .abbreviated, time: .shortened))**")
            lines.append("  \(entry.content)")
            if !entry.pointers.isEmpty {
                lines.append("  Tags: \(entry.pointers.map { "#\($0)" }.joined(separator: " "))")
            }
            lines.append("")
        }

        return lines.joined(separator: "\n")
    }

    // MARK: - Date Helper

    private func relativeDate(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "h:mm a"
            return "Today \u{00B7} \(formatter.string(from: date))"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            let days = calendar.dateComponents([.day], from: date, to: Date()).day ?? 0
            if days < 7 {
                return "\(days)d ago"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "MMM d"
                return formatter.string(from: date)
            }
        }
    }
}

// MARK: - Globe View (animated)

struct GlobeView: View {
    let tone: GlobeTone
    let size: CGFloat
    let entryCount: Int
    let pulse: Bool

    @State private var pulseScale: CGFloat = 1.0
    @State private var rotationDegrees: Double = 0

    private var base: Color { tone.base }
    private var edge: Color { tone.edge }
    private var highlight: Color {
        tone == .green ? Color(hex: 0xBBF7D0) : Color(hex: 0xFECACA)
    }

    // 5 particles: (angle in radians, radius fraction, diameter, opacity)
    private let particles: [(angle: Double, radius: Double, size: CGFloat, opacity: Double)] = [
        (-1.2, 0.18, 2.5, 0.85),
        (-0.6, 0.28, 2.0, 0.70),
        (-1.8, 0.35, 1.5, 0.55),
        ( 0.4, 0.42, 1.5, 0.40),
        ( 1.6, 0.38, 1.0, 0.30),
    ]

    var body: some View {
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

            // Main sphere — 4-stop gradient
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
        .onAppear {
            withAnimation(.linear(duration: 70).repeatForever(autoreverses: false)) {
                rotationDegrees = 360
            }
        }
        .onChange(of: entryCount) {
            guard pulse else { return }
            withAnimation(.easeOut(duration: 0.6)) { pulseScale = 1.04 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeOut(duration: 0.3)) { pulseScale = 1.0 }
            }
        }
    }
}
