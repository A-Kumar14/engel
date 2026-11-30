//
//  ConstellationDrawer.swift
//  engel
//
//  Detail drawer that slides up when a constellation node is tapped.

import SwiftUI
import SwiftData

struct ConstellationDrawer: View {
    let entry: SDEntry
    let linkCount: Int
    let connectedEntries: [SDEntry]
    let sharedTags: [String: [String]]

    private var toneDotColor: Color {
        switch entry.globe {
        case "green": return Color(hex: 0x5BC178)
        case "red": return Color(hex: 0xD86060)
        case "mixed": return Color(hex: 0xC4A84C)
        default: return .gray
        }
    }

    private var toneLabel: String {
        entry.globe.uppercased()
    }

    private var dateLabel: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: entry.createdAt, relativeTo: Date()).uppercased()
    }

    private var connectionReason: String {
        if connectedEntries.isEmpty {
            return "This fragment stands alone \u{2014} no shared tags with other entries yet."
        }
        let tagList = Set(sharedTags.values.flatMap { $0 })
        let tagStr = tagList.prefix(3).map { "#\($0)" }.joined(separator: ", ")
        let globes = Set(connectedEntries.map { $0.globe })
        let crossesGlobes = globes.count > 1
        if crossesGlobes {
            return "Connected across both globes through \(tagStr). The same thread runs through energy and friction."
        } else {
            return "Linked to \(connectedEntries.count) other fragment\(connectedEntries.count == 1 ? "" : "s") through \(tagStr)."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack(spacing: 8) {
                Circle()
                    .fill(toneDotColor)
                    .frame(width: 8, height: 8)
                Text("\(toneLabel)  \u{00B7}  \(dateLabel)")
                    .font(AppTypography.mono(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                Text("\(linkCount) link\(linkCount == 1 ? "" : "s")")
                    .font(AppTypography.mono(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.bottom, 12)

            // Body text
            Text(entry.content)
                .font(AppTypography.mono(size: 14, weight: .regular))
                .foregroundStyle(.white)
                .lineSpacing(14 * 0.55)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 12)

            // Tags
            if !entry.pointers.isEmpty {
                Text(entry.pointers.map { "#\($0)" }.joined(separator: " "))
                    .font(AppTypography.mono(size: 12, weight: .regular))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.bottom, 14)
            }

            // Why this node is connected
            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)
                .padding(.bottom, 12)

            HStack(spacing: 6) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
                Text("WHY IT\u{2019}S LINKED")
                    .font(AppTypography.mono(size: 10, weight: .semibold))
                    .tracking(0.6)
                    .foregroundStyle(.white.opacity(0.4))
            }
            .padding(.bottom, 8)

            Text(connectionReason)
                .font(AppTypography.mono(size: 12, weight: .regular))
                .foregroundStyle(.white.opacity(0.7))
                .lineSpacing(12 * 0.5)
                .fixedSize(horizontal: false, vertical: true)

            // Connected fragment previews
            if !connectedEntries.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(connectedEntries.prefix(3), id: \.persistentModelID) { linked in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(nodeColor(for: linked))
                                .frame(width: 6, height: 6)
                            Text(String(linked.content.prefix(60)) + (linked.content.count > 60 ? "..." : ""))
                                .font(AppTypography.mono(size: 11, weight: .regular))
                                .foregroundStyle(.white.opacity(0.45))
                                .lineLimit(1)
                        }
                    }
                }
                .padding(.top, 10)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal, 18)
        .padding(.bottom, 34)
    }

    private func nodeColor(for entry: SDEntry) -> Color {
        switch entry.globe {
        case "green": return Color(hex: 0x5BC178)
        case "red": return Color(hex: 0xD86060)
        case "mixed": return Color(hex: 0xC4A84C)
        default: return .gray.opacity(0.5)
        }
    }
}
