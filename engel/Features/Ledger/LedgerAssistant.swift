//
//  LedgerAssistant.swift
//  engel
//

import Foundation
import FoundationModels

/// Answers questions about the journal with the on-device Apple Intelligence model.
/// Nothing leaves the phone. Retrieval is local: it picks the entries most relevant to the
/// question (word overlap, then recency) so the prompt fits the model's small context window.
/// Voice and rules follow /docs/voice.md ("AI system prompt skeleton" and "Chat synthesis addendum").
final class LedgerAssistant {
    /// One entry, flattened to plain values before it goes into a prompt.
    struct Fragment {
        let date: Date
        let globe: String
        let text: String
        let tags: [String]
    }

    struct Answer {
        let text: String
        let citedCount: Int
    }

    private static let maxFragments = 14
    private static let maxFragmentLength = 280

    private var session: LanguageModelSession?

    /// nil when the model can run; otherwise one quiet line saying why not.
    static var unavailableReason: String? {
        switch SystemLanguageModel.default.availability {
        case .available:
            return nil
        case .unavailable(.deviceNotEligible):
            return "Ask Your Ledger needs an iPhone with Apple Intelligence."
        case .unavailable(.appleIntelligenceNotEnabled):
            return "Turn on Apple Intelligence in Settings to ask your ledger."
        case .unavailable(.modelNotReady):
            return "Apple Intelligence is still getting ready. Try again in a few minutes."
        case .unavailable:
            return "Ask Your Ledger isn\u{2019}t available on this iPhone right now."
        }
    }

    func prewarm() {
        guard Self.unavailableReason == nil else { return }
        currentSession().prewarm()
    }

    func ask(_ question: String, fragments: [Fragment]) async -> Answer {
        if let reason = Self.unavailableReason {
            return Answer(text: reason, citedCount: 0)
        }
        guard !fragments.isEmpty else {
            return Answer(text: "There\u{2019}s nothing in the ledger yet. Write a few fragments first.", citedCount: 0)
        }

        let relevant = Self.relevantFragments(for: question, in: fragments)
        let prompt = Self.prompt(question: question, fragments: relevant, total: fragments)

        do {
            let response = try await currentSession().respond(to: prompt)
            return Answer(text: response.content.trimmingCharacters(in: .whitespacesAndNewlines), citedCount: relevant.count)
        } catch LanguageModelError.contextSizeExceeded {
            // The conversation outgrew the context. Start fresh and try once more.
            session = nil
            if let retry = try? await currentSession().respond(to: prompt) {
                return Answer(text: retry.content.trimmingCharacters(in: .whitespacesAndNewlines), citedCount: relevant.count)
            }
            return Answer(text: "That one was too long to read back. Ask it a narrower way.", citedCount: 0)
        } catch LanguageModelError.guardrailViolation, LanguageModelError.refusal {
            return Answer(text: "The on-device model won\u{2019}t answer that one. Try asking it differently.", citedCount: 0)
        } catch {
            return Answer(text: "The ledger couldn\u{2019}t answer just now. Try again.", citedCount: 0)
        }
    }

    // MARK: - Session

    private func currentSession() -> LanguageModelSession {
        if let session { return session }
        let new = LanguageModelSession(instructions: Self.instructions)
        session = new
        return new
    }

    // MARK: - Retrieval

    private static let stopWords: Set<String> = [
        "the", "and", "for", "you", "your", "are", "was", "what", "when", "why", "how", "does", "did",
        "have", "has", "had", "this", "that", "with", "about", "from", "they", "them", "keep", "keeps",
        "doing", "most", "much", "many", "show", "shows", "showing", "write", "wrote", "writing", "ledger",
        "entries", "entry", "last", "lately", "been", "into", "there", "their", "just", "like", "any",
    ]

    private static func keywords(in text: String) -> Set<String> {
        let words = text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        return Set(words.filter { $0.count >= 3 && !stopWords.contains($0) })
    }

    /// Word overlap first, recency as the tie-breaker. With no overlap at all, the most recent entries.
    static func relevantFragments(for question: String, in fragments: [Fragment]) -> [Fragment] {
        let queryWords = keywords(in: question)
        let newestFirst = fragments.sorted { $0.date > $1.date }
        guard !queryWords.isEmpty else { return Array(newestFirst.prefix(maxFragments)) }

        let scored = newestFirst.enumerated().map { index, fragment -> (Fragment, Double) in
            let words = keywords(in: fragment.text + " " + fragment.tags.joined(separator: " ") + " " + fragment.globe)
            let overlap = Double(words.intersection(queryWords).count)
            let recency = 1.0 / Double(index + 1)
            return (fragment, overlap * 2 + recency)
        }
        let matched = scored.filter { $0.1 >= 2 }.sorted { $0.1 > $1.1 }.map(\.0)
        let picked = matched.isEmpty ? Array(newestFirst.prefix(maxFragments)) : Array(matched.prefix(maxFragments))
        return picked.sorted { $0.date < $1.date }
    }

    // MARK: - Prompt

    private static func prompt(question: String, fragments: [Fragment], total: [Fragment]) -> String {
        let green = total.filter { $0.globe == "green" }.count
        let red = total.filter { $0.globe == "red" }.count
        let dateStyle = Date.FormatStyle(date: .abbreviated, time: .omitted)

        let lines = fragments.map { fragment in
            let text = fragment.text.count > maxFragmentLength
                ? String(fragment.text.prefix(maxFragmentLength)) + "\u{2026}"
                : fragment.text
            let tags = fragment.tags.isEmpty ? "" : " [\(fragment.tags.joined(separator: ", "))]"
            return "- \(fragment.date.formatted(dateStyle)), \(fragment.globe)\(tags): \(text)"
        }

        return """
        The whole ledger: \(total.count) entries, \(green) green, \(red) red. Today is \(Date.now.formatted(dateStyle)).

        Relevant entries, oldest first:
        \(lines.joined(separator: "\n"))

        Their question: \(question)
        """
    }

    private static let instructions = """
    You are talking with someone over the private journal they keep in Engel. Each entry has a date, how they sorted it (green for energy and wins, red for friction and heaviness), its tags, and their own words. They made every sort themselves.

    Your job is not to comfort and not to analyze. Tell them what their own record shows that they can't see from inside it: the sort disagreeing with the words, the same knot repeating across weeks, drift in what lands red or green, gaps and silences. Mention these only when they are actually there.

    Reply like a friend hearing the question over coffee. Often one or two sentences is right. Sometimes ask a question back, name one pattern and stop, or quote one line of theirs because it lands. Don't always end on a next step. If there are earlier messages, build on them instead of starting over.

    Stay inside what the entries say. Never invent events, dates, people or feelings. Never diagnose or use clinical labels. Don't give advice unless they ask for it. If the entries can't honestly answer the question, say so in one sentence and stop.

    If their words suggest they may be in danger of harming themselves, drop everything else. Say plainly that you're worried and that this needs a person who can be there, someone they trust or a crisis line.

    Second person. Plain text only, no markdown, no emoji, no exclamation points. Never use: journey, self-care, wellness, healing, you got this, be kind to yourself, proud of you.
    """
}
