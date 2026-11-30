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
        if savedEntry != nil {
            echoesView
        } else {
            sortView
        }
    }

    // MARK: - Sort view (pre-save)

    private var sortView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sort")
                        .font(AppTypography.display(size: 24, weight: .regular))
                        .foregroundStyle(ThemeTokens.colors.ink)

                    Text(isTextPath ? "Place it where it belongs." : "The sort is the practice. Decide.")
                        .font(AppTypography.monoXS)
                        .foregroundStyle(ThemeTokens.colors.inkDim)
                }

                // Fragment text
                Text(transcriptResponse.transcript)
                    .font(AppTypography.display(size: 20, weight: .light))
                    .italic()
                    .foregroundStyle(ThemeTokens.colors.ink.opacity(0.88))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)

                // Low confidence warning — only meaningful when AI actually ran
                if !isTextPath && transcriptResponse.confidence < 0.7 {
                    Text("low confidence \u{00B7} review carefully")
                        .font(AppTypography.caption)
                        .tracking(0.4)
                        .foregroundStyle(ThemeTokens.colors.inkDim)
                }

                // Globe assignment
                VStack(alignment: .leading, spacing: 12) {
                    Text("ASSIGN TO GLOBE")
                        .font(AppTypography.caption)
                        .tracking(1.2)
                        .foregroundStyle(ThemeTokens.colors.inkDim)

                    HStack(spacing: 12) {
                        globeButton(label: "Green", globe: .green, color: ThemeTokens.colors.green)
                        globeButton(label: "Mixed", globe: .mixed, color: ThemeTokens.colors.inkDim)
                        globeButton(label: "Red", globe: .red, color: ThemeTokens.colors.red)
                    }
                }

                // Skip link
                Button {
                    onDone()
                } label: {
                    Text("skip for now")
                        .font(AppTypography.monoSM)
                        .foregroundStyle(ThemeTokens.colors.inkDim)
                        .underline()
                }
                .buttonStyle(.plain)

                // Tags note
                Text("Tags are assigned automatically after save.")
                    .font(AppTypography.monoXS)
                    .foregroundStyle(ThemeTokens.colors.inkFaint)

                // Save button
                Button {
                    save()
                } label: {
                    Text("Save to globe")
                        .font(AppTypography.mono(size: 13, weight: .semibold))
                        .tracking(0.6)
                        .frame(maxWidth: .infinity)
                }
                .foregroundStyle(ThemeTokens.colors.bgElevated)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ThemeTokens.colors.ink)
                )
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 24)
            .padding(.bottom, 48)
        }
        .background(Color(.systemBackground))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Echoes view (post-save)

    private var echoesView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                // Saved confirmation
                HStack(spacing: 8) {
                    Circle()
                        .fill(globeColor)
                        .frame(width: 8, height: 8)
                    Text("Saved to \(selectedGlobe.title.lowercased()) globe.")
                        .font(AppTypography.mono(size: 12, weight: .medium))
                        .foregroundStyle(ThemeTokens.colors.ink)
                }
                .padding(.top, 24)

                // The saved fragment
                Text(transcriptResponse.transcript)
                    .font(AppTypography.display(size: 18, weight: .light))
                    .italic()
                    .foregroundStyle(ThemeTokens.colors.ink.opacity(0.8))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 16)

                // Echoes section
                if isLoadingEchoes {
                    ProgressView()
                        .tint(ThemeTokens.colors.inkDim)
                        .padding(.top, 28)
                        .frame(maxWidth: .infinity)
                } else if !echoes.isEmpty {
                    echoCards
                } else {
                    // Placeholder: too few entries or nothing similar
                    Text(placeholders[placeholderIndex])
                        .font(AppTypography.mono(size: 13, weight: .regular))
                        .foregroundStyle(ThemeTokens.colors.inkDim)
                        .padding(.top, 28)
                }

                // Continue button
                Button {
                    onDone()
                } label: {
                    Text("Continue")
                        .font(AppTypography.mono(size: 13, weight: .semibold))
                        .tracking(0.6)
                        .frame(maxWidth: .infinity)
                }
                .foregroundStyle(ThemeTokens.colors.bgElevated)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ThemeTokens.colors.ink)
                )
                .buttonStyle(.plain)
                .padding(.top, 32)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 48)
        }
        .background(Color(.systemBackground))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .gesture(
            DragGesture(minimumDistance: 60, coordinateSpace: .local)
                .onEnded { value in
                    if value.translation.height > 80 {
                        onDone()
                    }
                }
        )
        .sheet(item: $detailEntry) { entry in
            NavigationStack {
                EntryDetailView(entry: entry)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Done") { detailEntry = nil }
                        }
                    }
            }
        }
    }

    private var echoCards: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("ECHOES")
                .font(AppTypography.caption)
                .tracking(1.2)
                .foregroundStyle(ThemeTokens.colors.inkDim)
                .padding(.top, 28)

            ForEach(Array(echoes.enumerated()), id: \.offset) { _, echo in
                Button {
                    detailEntry = echo.entry
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("You wrote this \(relativeDate(echo.entry.createdAt)).")
                            .font(AppTypography.mono(size: 11, weight: .semibold))
                            .foregroundStyle(ThemeTokens.colors.ink)

                        Text(echoExcerpt(echo.entry.content))
                            .font(AppTypography.mono(size: 13, weight: .regular))
                            .foregroundStyle(ThemeTokens.colors.inkDim)
                            .lineSpacing(13 * 0.45)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(ThemeTokens.colors.line, lineWidth: 1)
                            )
                    )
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

    private func globeButton(label: String, globe: GlobeType, color: Color) -> some View {
        let isSelected = selectedGlobe == globe

        return Button {
            selectedGlobe = globe
        } label: {
            Text(label)
                .font(AppTypography.mono(size: 13, weight: .semibold))
                .tracking(0.6)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(isSelected ? .white : ThemeTokens.colors.ink)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isSelected ? color : .clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isSelected ? color : ThemeTokens.colors.inkDim.opacity(0.4), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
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
