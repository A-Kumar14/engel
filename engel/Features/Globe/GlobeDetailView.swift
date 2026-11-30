//
//  GlobeDetailView.swift
//  engel
//

import SwiftUI
import SwiftData

/// One globe's fragments. Opens with a zoom from its field on Home.
struct GlobeDetailView: View {
    let tone: GlobeTone
    let onWrite: () -> Void
    let onSelect: (SDEntry) -> Void

    @Query private var entries: [SDEntry]

    init(
        tone: GlobeTone,
        onWrite: @escaping () -> Void,
        onSelect: @escaping (SDEntry) -> Void
    ) {
        self.tone = tone
        self.onWrite = onWrite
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
            for tag in entry.pointers where seen.insert(tag).inserted {
                result.append(tag)
            }
        }
        return result
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                GlobeHeader(tone: tone, count: entries.count)

                if entries.isEmpty {
                    GlobeEmptyState(onWrite: onWrite)
                } else {
                    if !allTags.isEmpty {
                        GlobeTags(tags: allTags)
                    }
                    GlobeFragments(entries: entries, onSelect: onSelect)
                }

                Text("Every fragment stays yours.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .navigationTitle(tone.label)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: exportText, preview: SharePreview("\(tone.label) Export")) {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
            }
        }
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
}

// MARK: - Sections

/// Signal dot and name, the count, and what this globe holds.
struct GlobeHeader: View {
    let tone: GlobeTone
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(tone.color)
                    .frame(width: 10, height: 10)
                Text(tone.hint)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text("\(count) \(count == 1 ? "fragment" : "fragments")")
                .font(.largeTitle.bold())
                .contentTransition(.numericText(value: Double(count)))
                .animation(.snappy, value: count)

            Text(tone.editorial)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

struct GlobeTags: View {
    let tags: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recurring tags")
                .font(.headline)

            WrappingHStack(spacing: 6) {
                ForEach(tags, id: \.self) { tag in
                    Text("#\(tag)")
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.fill.tertiary, in: .capsule)
                }
            }
        }
    }
}

struct GlobeFragments: View {
    let entries: [SDEntry]
    let onSelect: (SDEntry) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Fragments")
                .font(.headline)
                .padding(.bottom, 6)

            LazyVStack(spacing: 0) {
                ForEach(entries) { entry in
                    VStack(spacing: 0) {
                        Button {
                            onSelect(entry)
                        } label: {
                            EntryCard(entry: entry)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)

                        Divider()
                    }
                }
            }
        }
    }
}

struct GlobeEmptyState: View {
    let onWrite: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Nothing Here Yet", systemImage: "circle.dashed")
        } description: {
            Text("Nothing on your mind in this space, and that\u{2019}s fine.")
        } actions: {
            // In the content layer, so a bordered button rather than glass.
            Button("Write a Fragment", action: onWrite)
                .buttonStyle(.borderedProminent)
                // The accent is the label color, so the label takes the background color for contrast.
                .foregroundStyle(Color(.systemBackground))
                .buttonBorderShape(.capsule)
                .controlSize(.large)
        }
    }
}
