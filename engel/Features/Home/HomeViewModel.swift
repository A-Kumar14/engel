//
//  HomeViewModel.swift
//  engel
//

import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class HomeViewModel {
    // UI state
    var draftEntry = ""
    var isCreatingEntry = false
    var isGeneratingInsight = false
    var isOnline = false
    var errorMessage: String?
    var currentInsight: SDInsight?

    private let client: BackendClient

    init(client: BackendClient? = nil) {
        self.client = client ?? BackendClient()
    }

    // MARK: - Health

    /// Hits /api/health once and updates isOnline. Silent on failure.
    func checkHealth() async {
        do {
            _ = try await client.fetchHealth()
            isOnline = true
        } catch {
            isOnline = false
        }
    }

    /// Polls health every 30s until cancelled. Caller attaches via .task so
    /// SwiftUI cancels the loop when the view leaves the hierarchy.
    func pollHealth() async {
        while !Task.isCancelled {
            await checkHealth()
            try? await Task.sleep(for: .seconds(30))
        }
    }

    // MARK: - Auto-tagging

    func autoTag(entry: SDEntry, existingTags: [String], context: ModelContext) async {
        do {
            let tags = try await client.autoTag(content: entry.content, existingTags: existingTags)
            entry.pointers = tags
            entry.needsTagging = false
        } catch {
            // Backend unreachable — entry stays needsTagging = true for later backfill.
        }
    }

    func backfillTags(entries: [SDEntry], allEntries: [SDEntry], context: ModelContext) async {
        let untagged = entries.filter { $0.needsTagging }
        guard !untagged.isEmpty else { return }

        let existingTags = topTags(from: allEntries, limit: 30)
        for entry in untagged {
            do {
                let tags = try await client.autoTag(content: entry.content, existingTags: existingTags)
                entry.pointers = tags
                entry.needsTagging = false
            } catch {
                // Backend still unreachable — stop trying for this session.
                break
            }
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

    // MARK: - Embeddings

    func embedEntry(_ entry: SDEntry) async {
        do {
            let vector = try await client.embed(content: entry.content)
            entry.embedding = vector
        } catch {
            // Backend unreachable — entry stays without embedding, backfilled later.
        }
    }

    func backfillEmbeddings(entries: [SDEntry]) async {
        let missing = entries.filter { $0.embedding == nil }
        guard !missing.isEmpty else { return }
        for entry in missing {
            do {
                let vector = try await client.embed(content: entry.content)
                entry.embedding = vector
            } catch {
                break
            }
        }
    }

    // MARK: - Echoes (backend semantic search)

    /// Hits the backend's semantic search endpoint. Returns empty on failure
    /// so callers can render no-echoes gracefully without surfacing errors.
    func searchEchoes(query: String, k: Int = 3) async -> [SemanticSearchResult] {
        (try? await client.searchSemantic(query: query, k: k)) ?? []
    }

    // MARK: - Entry sync (fire-and-forget)

    /// Sends a freshly-saved local entry to the backend so semantic search can
    /// find it later. Silent on failure — local entry is the source of truth.
    func syncEntry(_ entry: SDEntry) async {
        let request = EntryCreateRequest(
            content: entry.content,
            source: entry.source,
            globe: entry.globeType,
            aiConfidence: entry.aiConfidence,
            pointers: entry.pointers.map { PointerCreateRequest(label: $0, source: "manual") }
        )
        _ = try? await client.createEntry(request)
    }

    // MARK: - Transcription (on-device)

    /// Transcribes on the device. The Debug "Use Mock Transcription" switch still returns a fake transcript.
    /// There's no AI globe suggestion yet, so confidence is 0 and the sort screen starts neutral.
    func transcribeAudio(fileURL: URL) async throws -> TranscriptResponse {
        if UserDefaults.standard.bool(forKey: "backendDevMode") {
            return try await client.transcribeAudio(fileURL: fileURL)
        }
        let text = try await OnDeviceTranscriber.transcribe(fileURL: fileURL)
        return TranscriptResponse(transcript: text, suggestedGlobe: .unsorted, suggestedPointers: [], confidence: 0)
    }

    // MARK: - Chat (ask your ledger)

    func askLedger(question: String) async -> LedgerMessage {
        do {
            let response = try await client.chat(question: question)
            return LedgerMessage(
                text: response.answer,
                isUser: false,
                citedCount: response.citedEntryIds.count
            )
        } catch {
            return LedgerMessage(
                text: "The ledger is unreachable right now. Try again later.",
                isUser: false,
                citedCount: 0
            )
        }
    }

    // MARK: - Insight generation (always local — 3.2)

    /// Surfaces the most recent insight on home. If the latest insight is older than
    /// 7 days (or none exists), runs the local heuristic and inserts a new one.
    /// Sets currentInsight regardless of which branch fires.
    func generateInsight(entries: [SDEntry], insights: [SDInsight], context: ModelContext) async {
        isGeneratingInsight = true
        defer { isGeneratingInsight = false }

        // Throttle: one per week. Surface the existing latest without regenerating.
        if let latest = insights.first {
            let oneWeekAgo = Date().addingTimeInterval(-7 * 86400)
            if latest.createdAt > oneWeekAgo {
                currentInsight = latest
                return
            }
        }

        guard entries.count >= 3 else {
            currentInsight = nil
            return
        }

        let insight = generateLocalInsight(from: entries)
        context.insert(insight)
        currentInsight = insight
    }

    private func generateLocalInsight(from entries: [SDEntry]) -> SDInsight {
        let green = entries.filter { $0.globe == "green" }
        let red = entries.filter { $0.globe == "red" }
        let greenCount = green.count
        let redCount = red.count

        // Asymmetry — require >= 8 total entries and 2.5:1 ratio (3.1)
        if greenCount + redCount >= 8 {
            let greenRatio = Double(greenCount) / Double(max(redCount, 1))
            let redRatio = Double(redCount) / Double(max(greenCount, 1))
            if greenRatio >= 2.5 || redRatio >= 2.5 {
                let dominant = greenCount > redCount ? "green" : "red"
                let quieter = dominant == "green" ? "red" : "green"
                return SDInsight(
                    insightType: .asymmetry,
                    title: "The \(dominant) globe is louder",
                    body: "Your recent fragments lean heavily \(dominant). The \(quieter) globe has been quieter. Not a problem \u{2014} just a pattern to notice.",
                    evidenceSummary: "\(greenCount) green, \(redCount) red across \(entries.count) entries"
                )
            }
        }

        // Drift — recent 5 vs prior 5
        let sorted = entries.sorted { $0.createdAt > $1.createdAt }
        let recent = Array(sorted.prefix(5))
        let older = Array(sorted.dropFirst(5).prefix(5))
        if !older.isEmpty {
            let recentGreen = Double(recent.filter { $0.globe == "green" }.count) / Double(recent.count)
            let olderGreen = Double(older.filter { $0.globe == "green" }.count) / Double(older.count)
            if abs(recentGreen - olderGreen) > 0.4 {
                let direction = recentGreen > olderGreen ? "greener" : "redder"
                return SDInsight(
                    insightType: .drift,
                    title: "Things have shifted \(direction) lately",
                    body: "Your recent entries feel different from earlier ones. Something may have changed \u{2014} or you're noticing different things.",
                    evidenceSummary: "Recent: \(Int(recentGreen * 100))% green vs earlier: \(Int(olderGreen * 100))% green"
                )
            }
        }

        // Silence — nothing in 3 days, but with at least 5 entries on record
        let threeDaysAgo = Date().addingTimeInterval(-3 * 86400)
        let recentEntries = entries.filter { $0.createdAt > threeDaysAgo }
        if recentEntries.isEmpty && entries.count >= 5 {
            return SDInsight(
                insightType: .silence,
                title: "It's been quiet",
                body: "No new fragments in the last few days. Sometimes silence is its own signal \u{2014} or you've just been busy.",
                evidenceSummary: "Last entry: \(sorted.first?.createdAt.formatted(date: .abbreviated, time: .omitted) ?? "unknown")"
            )
        }

        // Contradiction — same tags fueling both globes
        let greenPointers = Set(green.flatMap { $0.pointers })
        let redPointers = Set(red.flatMap { $0.pointers })
        let overlap = greenPointers.intersection(redPointers)
        if !overlap.isEmpty {
            let tags = overlap.prefix(3).map { "#\($0)" }.joined(separator: ", ")
            return SDInsight(
                insightType: .contradiction,
                title: "Same themes, different feelings",
                body: "The tags \(tags) appear in both globes. The same parts of life are fueling you and draining you.",
                evidenceSummary: "\(overlap.count) shared tags between green and red"
            )
        }

        // Nothing fired — honest question fallback (3.1)
        return SDInsight(
            insightType: .question,
            title: "Not enough signal yet",
            body: "Not enough signal yet to call a pattern. Keep going.",
            evidenceSummary: "\(greenCount) green, \(redCount) red across \(entries.count) entries"
        )
    }
}
