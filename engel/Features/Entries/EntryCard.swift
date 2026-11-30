//
//  EntryCard.swift
//  engel
//

import SwiftUI

// MARK: - Entry row

/// One fragment in a plain list: globe and time, the text, then its tags.
struct EntryCard: View {
    let entry: SDEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(tintColor)
                    .frame(width: 8, height: 8)
                Text(entry.globeType.title)
                Spacer()
                Text(entry.createdAt, format: .relative(presentation: .named))
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

            Text(entry.content)
                .font(.body)
                .foregroundStyle(.primary)
                .lineLimit(3)
                .multilineTextAlignment(.leading)

            if !entry.pointers.isEmpty {
                Text(entry.pointers.map { "#\($0)" }.joined(separator: "  "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
    }

    private var tintColor: Color {
        switch entry.globeType {
        case .green: return ThemeTokens.colors.green
        case .red: return ThemeTokens.colors.red
        case .mixed, .unsorted: return ThemeTokens.colors.inkFaint
        }
    }
}
