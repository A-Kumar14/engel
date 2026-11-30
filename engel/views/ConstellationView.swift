//
//  ConstellationView.swift
//  engel
//
//  Canvas-based 3D constellation globe. Uses Fibonacci sphere distribution
//  with manual projection instead of SceneKit (sufficient for ≤20 nodes at 60fps).

import SwiftUI
import SwiftData

struct ConstellationView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \SDEntry.createdAt, order: .reverse) private var allEntries: [SDEntry]

    @State private var rotationY: Double = 0
    @State private var rotationX: Double = 0.3
    @State private var idleAngle: Double = 0
    @State private var isDragging = false
    @State private var selectedEntryID: PersistentIdentifier?
    @State private var focusedChainIDs: Set<PersistentIdentifier> = []
    @State private var patternsRevealed = false

    private let sphereRadius: Double = 140

    // Derived links: entries sharing ≥1 pointer are linked.
    private var entryLinks: [(Int, Int)] {
        let entries = displayEntries
        var links: [(Int, Int)] = []
        for i in 0..<entries.count {
            for j in (i + 1)..<entries.count {
                let shared = Set(entries[i].pointers).intersection(Set(entries[j].pointers))
                if !shared.isEmpty {
                    links.append((i, j))
                }
            }
        }
        return links
    }

    private var displayEntries: [SDEntry] {
        Array(allEntries.prefix(20))
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            globeCanvas
            legend

            ScrollView(showsIndicators: false) {
                patternsSection
                    .padding(.top, 28)
                    .padding(.bottom, 40)
            }
        }
        .background(Color.black.ignoresSafeArea())
        .navigationBarHidden(true)
        .overlay(alignment: .bottom) {
            if let selectedID = selectedEntryID,
               let entry = displayEntries.first(where: { $0.persistentModelID == selectedID }) {
                let linkCount = countLinks(for: entry)
                let connected = connectedEntries(for: entry)
                let shared = sharedTagMap(for: entry)
                ConstellationDrawer(
                    entry: entry,
                    linkCount: linkCount,
                    connectedEntries: connected,
                    sharedTags: shared
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.78), value: selectedEntryID)
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(0.5)) {
                patternsRevealed = true
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .overlay(
                        Circle()
                            .stroke(.white.opacity(0.12), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text("CONSTELLATION")
                    .font(AppTypography.mono(size: 10, weight: .semibold))
                    .tracking(1.0)
                    .foregroundStyle(.white.opacity(0.5))
                Text("Your fragments, linked")
                    .font(AppTypography.display(size: 22, weight: .regular))
                    .foregroundStyle(.white)
            }

            Spacer()
        }
        .padding(.top, 60)
        .padding(.horizontal, 18)
        .padding(.bottom, 14)
    }

    // MARK: - Globe Canvas

    private var globeCanvas: some View {
        GeometryReader { proxy in
            let canvasSize = proxy.size
            TimelineView(.animation(paused: isDragging)) { timeline in
                let _ = updateIdleAngle(date: timeline.date)
                Canvas { context, size in
                let entries = displayEntries
                let points = SphereProjection.fibonacciSphere(count: entries.count)
                let currentYAngle = isDragging ? rotationY : rotationY + idleAngle
                let projected = points.map { p -> (CGPoint, Double) in
                    let r1 = SphereProjection.rotateY(p, angle: currentYAngle)
                    let r2 = SphereProjection.rotateX(r1, angle: rotationX)
                    return SphereProjection.project(r2, in: size, sphereRadius: sphereRadius)
                }

                // Draw sphere outline
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                var circlePath = Path()
                circlePath.addEllipse(in: CGRect(
                    x: center.x - sphereRadius,
                    y: center.y - sphereRadius,
                    width: sphereRadius * 2,
                    height: sphereRadius * 2
                ))
                context.stroke(circlePath, with: .color(.white.opacity(0.06)), lineWidth: 1)

                // Draw edges
                let links = entryLinks
                for (i, j) in links {
                    guard i < projected.count, j < projected.count else { continue }
                    let (ptA, dA) = projected[i]
                    let (ptB, dB) = projected[j]
                    let avgDepth = (dA + dB) / 2.0

                    let isChainEdge = hasFocus &&
                        focusedChainIDs.contains(entries[i].persistentModelID) &&
                        focusedChainIDs.contains(entries[j].persistentModelID)

                    let edgeOpacity = isChainEdge ? 0.85 : (hasFocus ? 0.06 : (0.25 + avgDepth * 0.25))
                    let edgeWidth = isChainEdge ? 1.0 : 0.6

                    var edgePath = Path()
                    edgePath.move(to: ptA)
                    edgePath.addLine(to: ptB)
                    context.stroke(edgePath, with: .color(.white.opacity(edgeOpacity)), lineWidth: edgeWidth)
                }

                // Draw nodes (back to front)
                let sortedIndices = (0..<entries.count).sorted { projected[$0].1 < projected[$1].1 }
                for idx in sortedIndices {
                    guard idx < projected.count else { continue }
                    let entry = entries[idx]
                    let (pt, depthScale) = projected[idx]
                    let weight = min(Double(entry.content.count) / 150.0, 1.0)
                    let baseRadius: Double = 3.6 + weight * 4.8
                    let nodeRadius = baseRadius * depthScale

                    let isSelected = entry.persistentModelID == selectedEntryID
                    let isFaded = hasFocus && !focusedChainIDs.contains(entry.persistentModelID)
                    let nodeOpacity = isFaded ? 0.12 : 1.0

                    let color = nodeColor(for: entry)

                    // Selection rings
                    if isSelected {
                        let ring1 = CGRect(x: pt.x - nodeRadius - 7, y: pt.y - nodeRadius - 7,
                                           width: (nodeRadius + 7) * 2, height: (nodeRadius + 7) * 2)
                        var ringPath1 = Path()
                        ringPath1.addEllipse(in: ring1)
                        context.stroke(ringPath1, with: .color(.white.opacity(0.85)), lineWidth: 1.5)

                        let ring2 = CGRect(x: pt.x - nodeRadius - 12, y: pt.y - nodeRadius - 12,
                                           width: (nodeRadius + 12) * 2, height: (nodeRadius + 12) * 2)
                        var ringPath2 = Path()
                        ringPath2.addEllipse(in: ring2)
                        context.stroke(ringPath2, with: .color(.white.opacity(0.35)), lineWidth: 1)
                    }

                    // Node dot
                    let rect = CGRect(x: pt.x - nodeRadius, y: pt.y - nodeRadius,
                                      width: nodeRadius * 2, height: nodeRadius * 2)
                    var nodePath = Path()
                    nodePath.addEllipse(in: rect)
                    context.fill(nodePath, with: .color(color.opacity(nodeOpacity)))
                }
            }
            .frame(height: 340)
            .contentShape(Rectangle())
            .gesture(dragGesture)
            .gesture(tapGesture(in: canvasSize))
            .drawingGroup()
            }
        }
        .frame(height: 340)
    }

    // MARK: - Legend

    private var legend: some View {
        HStack(spacing: 18) {
            legendDot(color: Color(hex: 0x5BC178), label: "GREEN")
            legendDot(color: Color(hex: 0xD86060), label: "RED")
            legendDot(color: Color(hex: 0xC4A84C), label: "MIXED")
        }
        .padding(.top, 10)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(AppTypography.mono(size: 10, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    // MARK: - Patterns Section

    private var patternsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Section header
            HStack(spacing: 8) {
                Image(systemName: "eye")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
                Text("PATTERNS WORTH NOTICING")
                    .font(AppTypography.mono(size: 10, weight: .semibold))
                    .tracking(1.0)
                    .foregroundStyle(.white.opacity(0.4))
            }
            .padding(.bottom, 16)
            .padding(.horizontal, 18)

            // Pattern cards
            VStack(spacing: 10) {
                ForEach(Array(computedPatterns.enumerated()), id: \.offset) { index, pattern in
                    patternCard(pattern: pattern, index: index)
                        .opacity(patternsRevealed ? 1 : 0)
                        .offset(y: patternsRevealed ? 0 : 16)
                        .animation(
                            .spring(response: 0.5, dampingFraction: 0.75).delay(Double(index) * 0.12),
                            value: patternsRevealed
                        )
                }
            }
            .padding(.horizontal, 18)
        }
    }

    private func patternCard(pattern: ConstellationPattern, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: pattern.icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(pattern.accentColor)
                Text(pattern.title)
                    .font(AppTypography.mono(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                if !pattern.tags.isEmpty {
                    Text(pattern.tags.prefix(2).map { "#\($0)" }.joined(separator: " "))
                        .font(AppTypography.mono(size: 10, weight: .regular))
                        .foregroundStyle(.white.opacity(0.3))
                }
            }

            Text(pattern.body)
                .font(AppTypography.mono(size: 12, weight: .regular))
                .foregroundStyle(.white.opacity(0.6))
                .lineSpacing(12 * 0.5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.white.opacity(0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    // MARK: - Pattern computation

    private var computedPatterns: [ConstellationPattern] {
        let entries = displayEntries
        guard !entries.isEmpty else { return [] }
        var patterns: [ConstellationPattern] = []

        // 1. Cross-globe tags (appear in both green and red)
        let greenTags = Set(entries.filter { $0.globe == "green" }.flatMap { $0.pointers })
        let redTags = Set(entries.filter { $0.globe == "red" }.flatMap { $0.pointers })
        let crossTags = greenTags.intersection(redTags)
        if !crossTags.isEmpty {
            let tagList = crossTags.prefix(3).joined(separator: ", ")
            patterns.append(ConstellationPattern(
                icon: "arrow.triangle.2.circlepath",
                title: "Same thread, both sides",
                body: "\(tagList) show\(crossTags.count == 1 ? "s" : "") up in both globes. The same part of life is giving you energy and draining it.",
                tags: Array(crossTags.prefix(3)),
                accentColor: Color(hex: 0xC4A84C)
            ))
        }

        // 2. Heaviest cluster (most-connected tag)
        let allTags = entries.flatMap { $0.pointers }
        let tagCounts = Dictionary(grouping: allTags, by: { $0 }).mapValues { $0.count }
        if let (topTag, count) = tagCounts.sorted(by: { $0.value > $1.value }).first, count >= 3 {
            let globesForTag = Set(entries.filter { $0.pointers.contains(topTag) }.map { $0.globe })
            let spread = globesForTag.count > 1 ? "across both globes" : "in the \(globesForTag.first ?? "same") globe"
            patterns.append(ConstellationPattern(
                icon: "circle.hexagongrid.fill",
                title: "#\(topTag) is your densest cluster",
                body: "\(count) fragments mention it \(spread). This is where your attention keeps returning.",
                tags: [topTag],
                accentColor: .white.opacity(0.7)
            ))
        }

        // 3. Globe balance
        let greenCount = entries.filter { $0.globe == "green" }.count
        let redCount = entries.filter { $0.globe == "red" }.count
        if greenCount > 0 && redCount > 0 {
            let ratio = Double(greenCount) / Double(greenCount + redCount)
            let leaning: String
            let color: Color
            if ratio > 0.65 {
                leaning = "The constellation leans green \u{2014} more energy and wins than friction right now."
                color = Color(hex: 0x5BC178)
            } else if ratio < 0.35 {
                leaning = "The constellation leans red \u{2014} more friction and heaviness showing up lately."
                color = Color(hex: 0xD86060)
            } else {
                leaning = "Green and red are roughly balanced. Both sides of your experience are present."
                color = .white.opacity(0.5)
            }
            patterns.append(ConstellationPattern(
                icon: "scale.3d",
                title: "\(greenCount) green, \(redCount) red",
                body: leaning,
                tags: [],
                accentColor: color
            ))
        }

        // 4. Isolated nodes
        let links = entryLinks
        let connectedIndices = Set(links.flatMap { [$0.0, $0.1] })
        let isolatedCount = entries.count - connectedIndices.count
        if isolatedCount > 0 && isolatedCount < entries.count {
            patterns.append(ConstellationPattern(
                icon: "circle.dashed",
                title: "\(isolatedCount) fragment\(isolatedCount == 1 ? " stands" : "s stand") alone",
                body: "Not connected to anything yet. As you add more entries, shared tags will draw new lines between them.",
                tags: [],
                accentColor: .white.opacity(0.35)
            ))
        }

        // 5. Recent burst
        let weekAgo = Date().addingTimeInterval(-7 * 86400)
        let recentCount = entries.filter { $0.createdAt > weekAgo }.count
        if recentCount >= 3 {
            patterns.append(ConstellationPattern(
                icon: "bolt",
                title: "\(recentCount) fragments this week",
                body: "You\u{2019}ve been noticing a lot. The constellation is growing.",
                tags: [],
                accentColor: Color(hex: 0x5BC178)
            ))
        }

        return patterns
    }

    // MARK: - Gestures

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                isDragging = true
                rotationY += value.translation.width * 0.008
                rotationX += value.translation.height * 0.008
            }
            .onEnded { _ in
                withAnimation(.interpolatingSpring(stiffness: 60, damping: 12)) {
                    isDragging = false
                }
            }
    }

    private func tapGesture(in size: CGSize) -> some Gesture {
        SpatialTapGesture()
            .onEnded { value in
                handleTap(at: value.location, in: size)
            }
    }

    // MARK: - Tap handling

    private func handleTap(at location: CGPoint, in size: CGSize) {
        let entries = displayEntries
        let points = SphereProjection.fibonacciSphere(count: entries.count)
        let currentYAngle = isDragging ? rotationY : rotationY + idleAngle

        var closestIdx: Int?
        var closestDist: Double = .infinity

        for (i, p) in points.enumerated() {
            let r1 = SphereProjection.rotateY(p, angle: currentYAngle)
            let r2 = SphereProjection.rotateX(r1, angle: rotationX)
            let (pt, _) = SphereProjection.project(r2, in: size, sphereRadius: sphereRadius)
            let dist = hypot(pt.x - location.x, pt.y - location.y)
            if dist < 24 && dist < closestDist {
                closestDist = dist
                closestIdx = i
            }
        }

        if let idx = closestIdx {
            let tapped = entries[idx]
            if selectedEntryID == tapped.persistentModelID {
                selectedEntryID = nil
                focusedChainIDs = []
            } else {
                selectedEntryID = tapped.persistentModelID
                focusedChainIDs = buildChain(from: idx, entries: entries, depth: 2)
            }
        } else {
            selectedEntryID = nil
            focusedChainIDs = []
        }
    }

    // MARK: - BFS chain

    private func buildChain(from startIdx: Int, entries: [SDEntry], depth: Int) -> Set<PersistentIdentifier> {
        let links = entryLinks
        var adjacency: [Int: [Int]] = [:]
        for (i, j) in links {
            adjacency[i, default: []].append(j)
            adjacency[j, default: []].append(i)
        }

        var visited: Set<Int> = [startIdx]
        var queue: [(Int, Int)] = [(startIdx, 0)]
        var head = 0

        while head < queue.count {
            let (node, dist) = queue[head]
            head += 1
            guard dist < depth else { continue }
            for neighbor in adjacency[node, default: []] where !visited.contains(neighbor) {
                visited.insert(neighbor)
                queue.append((neighbor, dist + 1))
            }
        }

        return Set(visited.map { entries[$0].persistentModelID })
    }

    // MARK: - Helpers

    private var hasFocus: Bool { selectedEntryID != nil }

    private func nodeColor(for entry: SDEntry) -> Color {
        switch entry.globe {
        case "green": return Color(hex: 0x5BC178)
        case "red": return Color(hex: 0xD86060)
        case "mixed": return Color(hex: 0xC4A84C)
        default: return .gray.opacity(0.5)
        }
    }

    private func countLinks(for entry: SDEntry) -> Int {
        guard let idx = displayEntries.firstIndex(where: { $0.persistentModelID == entry.persistentModelID }) else { return 0 }
        return entryLinks.filter { $0.0 == idx || $0.1 == idx }.count
    }

    private func connectedEntries(for entry: SDEntry) -> [SDEntry] {
        let entries = displayEntries
        guard let idx = entries.firstIndex(where: { $0.persistentModelID == entry.persistentModelID }) else { return [] }
        let neighborIndices = entryLinks.compactMap { link -> Int? in
            if link.0 == idx { return link.1 }
            if link.1 == idx { return link.0 }
            return nil
        }
        return neighborIndices.map { entries[$0] }
    }

    private func sharedTagMap(for entry: SDEntry) -> [String: [String]] {
        let entries = displayEntries
        guard let idx = entries.firstIndex(where: { $0.persistentModelID == entry.persistentModelID }) else { return [:] }
        let entryTags = Set(entry.pointers)
        var result: [String: [String]] = [:]
        let neighborIndices = entryLinks.compactMap { link -> Int? in
            if link.0 == idx { return link.1 }
            if link.1 == idx { return link.0 }
            return nil
        }
        for ni in neighborIndices {
            let neighbor = entries[ni]
            let shared = entryTags.intersection(Set(neighbor.pointers))
            let preview = String(neighbor.content.prefix(30))
            for tag in shared {
                result[preview, default: []].append(tag)
            }
        }
        return result
    }

    @discardableResult
    private func updateIdleAngle(date: Date) -> Bool {
        if !isDragging {
            idleAngle += 0.0028
        }
        return true
    }
}

// MARK: - Pattern model

private struct ConstellationPattern {
    let icon: String
    let title: String
    let body: String
    let tags: [String]
    let accentColor: Color
}
