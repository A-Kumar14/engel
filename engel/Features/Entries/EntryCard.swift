//
//  EntryCard.swift
//  engel
//

import SwiftUI

// MARK: - Entry card

struct EntryCard: View {
    let entry: SDEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(entry.globeType.title)
                    .font(.caption)
                    .foregroundStyle(tintColor.opacity(0.88))

                Spacer()

                Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Text(entry.content)
                .font(.body)
                .foregroundStyle(.primary.opacity(0.92))
                .lineLimit(4)
                .multilineTextAlignment(.leading)

            if !entry.pointers.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(entry.pointers, id: \.self) { pointer in
                            Text("#\(pointer)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(.primary.opacity(0.08))
                                )
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private var tintColor: Color {
        switch entry.globeType {
        case .green: return ThemeTokens.colors.green
        case .red: return ThemeTokens.colors.red
        case .mixed, .unsorted: return ThemeTokens.colors.inkDim
        }
    }
}
