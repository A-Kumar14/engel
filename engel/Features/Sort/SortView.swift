//
//  SortView.swift
//  engel
//

import SwiftUI
import SwiftData

struct SortView: View {
    let transcriptResponse: TranscriptResponse
    let source: String
    let onDone: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SDEntry.createdAt, order: .reverse) private var allEntries: [SDEntry]

    @State private var selectedGlobe: GlobeType
    @State private var viewModel = HomeViewModel()

    // Post-save echo state
    @State private var savedEntry: SDEntry?
    @State private var echoes: [(entry: SDEntry, score: Float)] = []
    @State private var isLoadingEchoes = false
    @State private var placeholderIndex: Int = Int.random(in: 0..<3)
    @State private var detailEntry: SDEntry?

    private let placeholders = [
        "Not enough yet. The ledger needs entries before it can show you anything.",
        "Too early to surface patterns. Keep writing.",
        "The ledger is still sparse. Connections appear with time and entries.",
    ]

    init(
        transcriptResponse: TranscriptResponse,
        source: String,
        onDone: @escaping () -> Void
    ) {
        self.transcriptResponse = transcriptResponse
        self.source = source
        self.onDone = onDone

        let initialGlobe: GlobeType
        if source == "text" {
            initialGlobe = .mixed
        } else {
            initialGlobe = switch transcriptResponse.suggestedGlobe {
            case .green: .green
            case .red: .red
            case .mixed: .mixed
            default: .mixed
            }
        }
        _selectedGlobe = State(initialValue: initialGlobe)
    }

    private var isTextPath: Bool { source == "text" }

    var body: some View {
        Group {
            if savedEntry != nil {
                echoesView
                    .transition(.blurReplace)
            } else {
                sortView
                    .transition(.blurReplace)
            }
        }
        .animation(.smooth, value: savedEntry != nil)
        .background(ThemeTokens.colors.bg)
        .navigationTitle(savedEntry == nil ? "Sort" : "Saved")
        .navigationSubtitle(savedEntry == nil
            ? (isTextPath ? "Place it where it belongs." : "The sort is the practice. Decide.")
            : "")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(savedEntry != nil)
    }

    // MARK: - Sort view (pre-save)

    private var sortView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(transcriptResponse.transcript)
                    .font(.title3)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Low confidence warning, only meaningful when AI actually ran
                if !isTextPath && transcriptResponse.confidence < 0.7 {
                    Label("Low confidence. Review carefully.", systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Assign to globe")
                        .font(.headline)

                    GlassEffectContainer(spacing: 10) {
                        HStack(spacing: 10) {
                            globeButton(.green, tint: ThemeTokens.colors.greenInk)
                            globeButton(.mixed, tint: ThemeTokens.colors.ink)
                            globeButton(.red, tint: ThemeTokens.colors.redInk)
                        }
                        .controlSize(.large)
                        .buttonBorderShape(.capsule)
                    }

                    Text("Tags are assigned automatically after save.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: save) {
                Text("Save to globe")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Skip", action: onDone)
            }
        }
    }

    // MARK: - Echoes view (post-save)

    private var echoesView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label {
                    Text("Saved to \(selectedGlobe.title.lowercased()) globe.")
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(globeColor)
                        .symbolEffect(.bounce, options: .nonRepeating, value: savedEntry != nil)
                }
                .font(.headline)

                Text(transcriptResponse.transcript)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if isLoadingEchoes {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 12)
                } else if !echoes.isEmpty {
                    echoCards
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else {
                    // Placeholder: too few entries or nothing similar
                    Text(placeholders[placeholderIndex])
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 12)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .animation(.smooth, value: echoes.count)
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: onDone) {
                Text("Continue")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .buttonBorderShape(.capsule)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .sheet(item: $detailEntry) { entry in
            NavigationStack {
                EntryDetailView(entry: entry)
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var echoCards: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Echoes")
                .font(.headline)
                .padding(.top, 12)

            ForEach(Array(echoes.enumerated()), id: \.offset) { _, echo in
                Button {
                    detailEntry = echo.entry
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("You wrote this \(relativeDate(echo.entry.createdAt)).")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)

                        Text(echoExcerpt(echo.entry.content))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.fill.quinary, in: .rect(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func echoExcerpt(_ content: String) -> String {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > 100 else { return trimmed }
        return String(trimmed.prefix(100)).trimmingCharacters(in: .whitespacesAndNewlines) + "\u{2026}"
    }

    // MARK: - Globe button

    /// The selected globe is a prominent glass capsule in its color; the others are plain glass.
    @ViewBuilder
    private func globeButton(_ globe: GlobeType, tint: Color) -> some View {
        let label = Text(globe.title).frame(maxWidth: .infinity)
        if selectedGlobe == globe {
            Button { } label: { label }
                .buttonStyle(.glassProminent)
                .tint(tint)
                .accessibilityAddTraits(.isSelected)
        } else {
            Button {
                withAnimation(.snappy) { selectedGlobe = globe }
            } label: { label }
                .buttonStyle(.glass)
        }
    }

    // MARK: - Save

    private func save() {
        let entry = SDEntry(
            content: transcriptResponse.transcript,
            source: source,
            globe: selectedGlobe,
            needsTagging: true
        )
        modelContext.insert(entry)
        savedEntry = entry

        // Push to backend so semantic search can find this entry later.
        // Fire-and-forget: local is source of truth, silent if offline.
        Task {
            await viewModel.syncEntry(entry)
        }

        // Auto-tag in background
        let existingTags = topTags(from: allEntries, limit: 30)
        Task {
            await viewModel.autoTag(entry: entry, existingTags: existingTags, context: modelContext)
        }

        // Backend semantic search — only when online. Silent skip otherwise.
        let priorEntries = allEntries.filter { $0.persistentModelID != entry.persistentModelID }
        let hasSufficientPrior = priorEntries.count >= 5

        if hasSufficientPrior && viewModel.isOnline {
            isLoadingEchoes = true
            Task {
                let results = await viewModel.searchEchoes(query: entry.content, k: 3)
                echoes = matchEchoes(results, in: priorEntries)
                isLoadingEchoes = false
            }
        }
    }

    /// Maps a backend SemanticSearchResult back to the local SDEntry by content,
    /// dropping any result that doesn't have a local counterpart yet (e.g. when
    /// the just-saved entry's POST has not landed).
    private func matchEchoes(_ results: [SemanticSearchResult], in priorEntries: [SDEntry]) -> [(entry: SDEntry, score: Float)] {
        results.compactMap { result in
            guard let local = priorEntries.first(where: { $0.content == result.entry.content }) else {
                return nil
            }
            return (entry: local, score: result.score)
        }
    }

    private func topTags(from entries: [SDEntry], limit: Int) -> [String] {
        var counts: [String: Int] = [:]
        for entry in entries {
            for tag in entry.pointers {
                counts[tag, default: 0] += 1
            }
        }
        return counts
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map(\.key)
    }

    // MARK: - Helpers

    private var globeColor: Color {
        switch selectedGlobe {
        case .green: ThemeTokens.colors.green
        case .red: ThemeTokens.colors.red
        case .mixed, .unsorted: ThemeTokens.colors.inkDim
        }
    }

    private func relativeDate(_ date: Date) -> String {
        let days = Calendar.current.dateComponents([.day], from: date, to: Date()).day ?? 0
        if days == 0 { return "earlier today" }
        if days == 1 { return "yesterday" }
        if days < 7 { return "\(days) days ago" }
        if days < 30 { return "\(days / 7) week\(days / 7 == 1 ? "" : "s") ago" }
        return "on \(date.formatted(date: .abbreviated, time: .omitted))"
    }
}
