//
//  PointerCloudView.swift
//  engel
//

import SwiftUI
import SwiftData

// MARK: - Pointer Cloud View

struct PointerCloudView: View {
    @Query(sort: \SDEntry.createdAt, order: .reverse) private var entries: [SDEntry]
    @Environment(\.modelContext) private var modelContext

    @State private var cachedPointerCounts: [(tag: String, count: Int)] = []
    @State private var cachedCountMap: [String: Int] = [:]

    private var cacheToken: String {
        // Cheap token: updates when entries or their pointer counts change.
        let pointerTotal = entries.reduce(0) { $0 + $1.pointers.count }
        let latest = entries.first?.createdAt.timeIntervalSince1970 ?? 0
        return "\(entries.count)-\(pointerTotal)-\(Int(latest))"
    }

    private func rebuildCache() {
        var counts: [String: Int] = [:]
        for entry in entries {
            for pointer in entry.pointers {
                counts[pointer, default: 0] += 1
            }
        }
        cachedCountMap = counts
        cachedPointerCounts = counts
            .map { (tag: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Text("All tags across your entries. Tap to remove a tag from every entry that uses it.")
                    .font(AppTypography.monoXS)
                    .foregroundStyle(ThemeTokens.colors.inkDim)

                if cachedPointerCounts.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No tags yet")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(ThemeTokens.colors.ink.opacity(0.9))

                        Text("Tags are added during the Sort step after capturing a fragment.")
                            .font(AppTypography.monoSM)
                            .foregroundStyle(ThemeTokens.colors.inkDim)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 110), spacing: 10)],
                        alignment: .leading,
                        spacing: 10
                    ) {
                        ForEach(cachedPointerCounts, id: \.tag) { item in
                            pointerBubble(tag: item.tag, count: item.count)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 24)
            .padding(.bottom, 48)
        }
        .navigationTitle("Tags")
        .navigationBarTitleDisplayMode(.large)
        .task(id: cacheToken) {
            rebuildCache()
        }
        .alert("Remove tag?", isPresented: $showDeleteAlert, presenting: tagToDelete) { tag in
            Button("Remove from all entries", role: .destructive) {
                removeTag(tag)
            }
            Button("Cancel", role: .cancel) {}
        } message: { tag in
            Text("This will remove #\(tag) from \(cachedCountMap[tag, default: 0]) entries.")
        }
    }

    @State private var tagToDelete: String?
    @State private var showDeleteAlert = false

    private func pointerBubble(tag: String, count: Int) -> some View {
        Button {
            tagToDelete = tag
            showDeleteAlert = true
        } label: {
            HStack(spacing: 6) {
                Text("#\(tag)")
                    .font(AppTypography.mono(size: 12, weight: .medium))
                Text("\(count)")
                    .font(AppTypography.mono(size: 10, weight: .regular))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(Color(.secondarySystemBackground))
            )
        }
        .buttonStyle(.plain)
    }

    private func removeTag(_ tag: String) {
        for entry in entries where entry.pointers.contains(tag) {
            entry.pointers.removeAll { $0 == tag }
        }
    }
}
