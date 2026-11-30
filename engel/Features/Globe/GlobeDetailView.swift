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
                hero

                if entries.isEmpty {
                    emptyState
                } else {
                    if !allTags.isEmpty {
                        tagsSection
                    }
                    fragmentsSection
                }

                Text("Every fragment stays yours.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(ThemeTokens.colors.bg)
        .navigationTitle(tone.label)
        .navigationSubtitle(tone.hint)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: exportText, preview: SharePreview("\(tone.label) export")) {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
            }
        }
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(spacing: 12) {
            EngelField(tone: tone == .green ? .green : .red, size: 200)

            Text("\(entries.count)")
                .font(.largeTitle.bold())
                .contentTransition(.numericText(value: Double(entries.count)))
                .animation(.snappy, value: entries.count)

            Text(tone.editorial)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    // MARK: - Tags

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recurring tags")
                .font(.headline)

            WrappingHStack(spacing: 6) {
                ForEach(allTags, id: \.self) { tag in
                    Text("#\(tag)")
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.fill.tertiary, in: .capsule)
                }
            }
        }
    }

    // MARK: - Fragments

    private var fragmentsSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Fragments")
                .font(.headline)
                .padding(.bottom, 6)

            LazyVStack(spacing: 0) {
                ForEach(entries) { entry in
                    Button {
                        onSelect(entry)
                    } label: {
                        EntryCard(entry: entry)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)

                    if entry.id != entries.last?.id {
                        Divider()
                    }
                }
            }
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Nothing here yet", systemImage: "circle.dashed")
        } description: {
            Text("Nothing on your mind in this space, and that\u{2019}s fine.")
        } actions: {
            Button("Write a fragment", action: onWrite)
                .buttonStyle(.glassProminent)
                .controlSize(.large)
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
