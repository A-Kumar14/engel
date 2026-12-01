//
//  LedgerAssistant.swift
//  engel
//

import Foundation
import FoundationModels
import NaturalLanguage

/// The voice behind Ask Your Ledger: a warm, honest friend who has read the whole journal.
/// Runs on the device with Apple Intelligence; nothing leaves the phone.
///
/// Each turn: the person's message comes first, a few journal entries that actually bear on it
/// come second, and a per-turn "move" keeps replies from collapsing into one template.
/// The crisis check runs before this is ever called (see CrisisCheck). Voice: /docs/voice.md.
final class LedgerAssistant {
    struct Fragment {
        let date: Date
        let globe: String
        let text: String
        let tags: [String]

        fileprivate var key: String { "\(date.timeIntervalSince1970)|\(text.prefix(40))" }
    }

    struct PastTurn {
        let text: String
        let isUser: Bool
    }

    struct Reply {
        let text: String
        /// True for a system notice (unavailable, refused, failed) rather than a real reply.
        let isNotice: Bool
    }

    /// What this reply should do. Chosen per turn so replies vary the way a person's do.
    private enum Move: CaseIterable {
        case reflect, answer, quote, pattern, challenge, curious

        var instruction: String {
            switch self {
            case .reflect:
                "Start by saying back, in your own words, what you heard and how it seems to sit with them. Stay with them. Don't rush to patterns or fixes."
            case .answer:
                "They asked something real. Answer it directly and honestly, in your own words, using what's in their journal."
            case .quote:
                "Bring in one specific thing they wrote before, briefly, because it connects to what they just said."
            case .pattern:
                "If something keeps repeating across their entries and it bears on this, name it plainly, once."
            case .challenge:
                "If they're being harder on themselves than their own record supports, push back gently with their evidence: wins they brushed off, times it went differently."
            case .curious:
                "Get curious about what's underneath what they said, and ask one honest question about it."
            }
        }
    }

    private static let maxFirstTurnFragments = 10
    private static let maxFollowUpFragments = 4
    private static let maxFragmentLength = 240

    private var session: LanguageModelSession?
    private var sentFragmentKeys = Set<String>()
    private var lastMove: Move?
    private var lastOpening = ""
    private var turnCount = 0

    // MARK: - Availability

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

    // MARK: - Reply

    /// - Parameters:
    ///   - history: earlier turns of this conversation, used only when resuming it in a fresh session.
    func reply(
        to message: String,
        crisis: CrisisLevel,
        fragments: [Fragment],
        memory: [String],
        history: [PastTurn]
    ) async -> Reply {
        if let reason = Self.unavailableReason {
            return Reply(text: reason, isNotice: true)
        }

        let isFirstTurn = session == nil
        let move = chooseMove(for: message, crisis: crisis)
        let relevant = relevantFragments(for: message, in: fragments, limit: isFirstTurn ? Self.maxFirstTurnFragments : Self.maxFollowUpFragments)
        let prompt = buildPrompt(
            message: message,
            move: move,
            crisis: crisis,
            fragments: relevant,
            memory: isFirstTurn ? memory : [],
            history: isFirstTurn ? history : []
        )

        do {
            var text = try await respond(prompt)
            // A person rarely opens two replies in a row the same way.
            if !lastOpening.isEmpty, opening(of: text) == lastOpening {
                text = try await respond(prompt + "\n\nOpen differently than your last reply.")
            }
            commit(move: move, fragments: relevant, reply: text)
            return Reply(text: text, isNotice: false)
        } catch LanguageModelError.contextSizeExceeded {
            // The conversation outgrew the model's memory. Start fresh with recent turns and retry once.
            resetSession()
            let retryPrompt = buildPrompt(message: message, move: move, crisis: crisis, fragments: relevant, memory: memory, history: Array(history.suffix(6)))
            if let text = try? await respond(retryPrompt) {
                commit(move: move, fragments: relevant, reply: text)
                return Reply(text: text, isNotice: false)
            }
            return Reply(text: "I lost the thread there. Can you say that again, maybe a bit shorter?", isNotice: true)
        } catch LanguageModelError.guardrailViolation, LanguageModelError.refusal {
            return Reply(text: "Apple\u{2019}s on-device model won\u{2019}t respond to that one. Try putting it another way.", isNotice: true)
        } catch {
            return Reply(text: "Something went wrong on my end. Try that again.", isNotice: true)
        }
    }

    private func respond(_ prompt: String) async throws -> String {
        let response = try await currentSession().respond(to: prompt, options: GenerationOptions(temperature: 0.8))
        return Self.clean(response.content)
    }

    private func commit(move: Move, fragments: [Fragment], reply: String) {
        lastMove = move
        lastOpening = opening(of: reply)
        turnCount += 1
        sentFragmentKeys.formUnion(fragments.map(\.key))
    }

    // MARK: - Moves

    private func chooseMove(for message: String, crisis: CrisisLevel) -> Move {
        if crisis == .heavy { return .reflect }

        let lowered = message.lowercased().trimmingCharacters(in: .whitespaces)
        let questionStarts = ["why", "how", "what", "should", "is ", "do ", "does", "can ", "am i", "will"]
        if lowered.contains("?") || questionStarts.contains(where: lowered.hasPrefix) {
            return .answer
        }
        if message.count > 280, lastMove != .reflect {
            return .reflect
        }
        let rotation: [Move] = [.pattern, .quote, .challenge, .curious, .reflect]
        var move = rotation[turnCount % rotation.count]
        if move == lastMove { move = rotation[(turnCount + 1) % rotation.count] }
        return move
    }

    // MARK: - Prompt

    private func buildPrompt(
        message: String,
        move: Move,
        crisis: CrisisLevel,
        fragments: [Fragment],
        memory: [String],
        history: [PastTurn]
    ) -> String {
        var sections: [String] = []

        if !memory.isEmpty {
            sections.append("What you remember about them from before:\n" + memory.map { "- \($0)" }.joined(separator: "\n"))
        }
        if !history.isEmpty {
            let lines = history.map { "\($0.isUser ? "Them" : "You"): \(Self.truncate($0.text, to: 300))" }
            sections.append("Earlier in this conversation:\n" + lines.joined(separator: "\n"))
        }
        if !fragments.isEmpty {
            let header = sentFragmentKeys.isEmpty ? "From their journal, oldest first:" : "A few more journal entries that might matter:"
            sections.append(header + "\n" + fragments.map(Self.line(for:)).joined(separator: "\n"))
        }

        sections.append("They just said:\n\"\(message)\"")

        var guidance = ["For this reply: \(move.instruction)"]
        if move != .curious { guidance.append("Don't end with a question this time.") }
        guidance.append(message.count < 80
            ? "Keep it short, a line or two, like a text back."
            : "A few sentences, like a thoughtful text from a friend. No lists.")
        if crisis == .heavy {
            guidance.append("They sound low. Be gentle and present. No patterns or advice right now; just be with them.")
        }
        sections.append(guidance.joined(separator: " "))

        return sections.joined(separator: "\n\n")
    }

    private static func line(for fragment: Fragment) -> String {
        let date = fragment.date.formatted(.dateTime.month(.abbreviated).day())
        let tags = fragment.tags.isEmpty ? "" : " [\(fragment.tags.joined(separator: ", "))]"
        return "- \(date), \(fragment.globe)\(tags): \(truncate(fragment.text, to: maxFragmentLength))"
    }

    // MARK: - Retrieval

    private let embedding = NLEmbedding.sentenceEmbedding(for: .english)

    /// Meaning first (sentence embeddings, so "alone" finds "lonely"), shared words second,
    /// recency as a tie-breaker. Skips entries already sent in this conversation.
    private func relevantFragments(for message: String, in fragments: [Fragment], limit: Int) -> [Fragment] {
        let candidates = fragments.filter { !sentFragmentKeys.contains($0.key) }
        guard !candidates.isEmpty else { return [] }
        let newestFirst = candidates.sorted { $0.date > $1.date }
        let queryWords = Self.keywords(in: message)

        let scored = newestFirst.enumerated().map { index, fragment -> (Fragment, Double) in
            var score = 0.0
            if let embedding {
                // Cosine distance: 0 is identical, 2 is opposite.
                let distance = embedding.distance(between: message, and: fragment.text, distanceType: .cosine)
                score += max(0, 1.2 - distance) * 3
            }
            let words = Self.keywords(in: fragment.text + " " + fragment.tags.joined(separator: " "))
            score += Double(words.intersection(queryWords).count) * 1.5
            score += 0.6 / Double(index + 1)
            return (fragment, score)
        }

        return scored.sorted { $0.1 > $1.1 }
            .prefix(limit)
            .map(\.0)
            .sorted { $0.date < $1.date }
    }

    private static let stopWords: Set<String> = [
        "the", "and", "for", "you", "your", "are", "was", "what", "when", "why", "how", "does", "did",
        "have", "has", "had", "this", "that", "with", "about", "from", "they", "them", "just", "like",
        "really", "feel", "feeling", "know", "dont", "its", "im", "ive", "been", "into", "there", "any",
    ]

    private static func keywords(in text: String) -> Set<String> {
        let words = text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        return Set(words.filter { $0.count >= 3 && !stopWords.contains($0) })
    }

    // MARK: - Titles and memory

    @Generable
    struct ConversationTitle {
        @Guide(description: "A short title for this conversation, 2 to 5 words, in title case. Names the topic, like 'Slow Replies' or 'Gym and Motivation'. No quotes, no names of people.")
        var text: String
    }

    @Generable
    struct MemoryNotes {
        @Guide(description: "Up to 3 short notes worth remembering about this person for future conversations: people in their life by role only (never names), recurring themes, things that help them. Each under 15 words, written in second person. Empty if nothing new.", .maximumCount(3))
        var notes: [String]
    }

    /// A short title for a new conversation. Falls back to the first words of their message.
    static func title(forFirstMessage message: String) async -> String {
        let fallback = message.split(separator: " ").prefix(5).joined(separator: " ").capitalized
        guard unavailableReason == nil else { return fallback }
        let session = LanguageModelSession()
        let result = try? await session.respond(
            to: "Give a short title for a conversation that starts with this message:\n\"\(truncate(message, to: 400))\"",
            generating: ConversationTitle.self
        )
        let title = result?.content.text.trimmingCharacters(in: .whitespacesAndNewlines.union(.init(charactersIn: "\"'"))) ?? ""
        return title.isEmpty ? fallback : title
    }

    /// New things to remember from a finished conversation, skipping what's already remembered.
    static func memoryNotes(from turns: [PastTurn], existing: [String]) async -> [String] {
        guard unavailableReason == nil, turns.filter(\.isUser).count >= 2 else { return [] }
        let transcript = turns.suffix(12).map { "\($0.isUser ? "Them" : "You"): \(truncate($0.text, to: 300))" }.joined(separator: "\n")
        let known = existing.isEmpty ? "" : "\n\nAlready remembered (don't repeat these):\n" + existing.map { "- \($0)" }.joined(separator: "\n")
        let session = LanguageModelSession()
        guard let result = try? await session.respond(
            to: "Read this conversation and note anything worth remembering about the person.\n\n\(transcript)\(known)",
            generating: MemoryNotes.self
        ) else { return [] }
        let existingLowered = Set(existing.map { $0.lowercased() })
        return result.content.notes
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !existingLowered.contains($0.lowercased()) }
    }

    // MARK: - Session

    private func currentSession() -> LanguageModelSession {
        if let session { return session }
        let new = LanguageModelSession(instructions: Self.instructions)
        session = new
        return new
    }

    private func resetSession() {
        session = nil
        sentFragmentKeys.removeAll()
    }

    // MARK: - Text helpers

    private func opening(of text: String) -> String {
        text.lowercased().split(separator: " ").prefix(4).joined(separator: " ")
    }

    private static func truncate(_ text: String, to length: Int) -> String {
        text.count > length ? String(text.prefix(length)) + "\u{2026}" : text
    }

    /// Strips markdown and the robotic openers a small model sometimes adds.
    private static func clean(_ text: String) -> String {
        var result = text
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "#", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        // "I see that it piled up" -> "It piled up". Counselor openers make it read like a bot.
        // Only "that" and "the way": stripping "how" leaves broken word order.
        if let match = result.firstMatch(of: /^(?i:i (?:can )?(?:hear|see|notice|sense) (?:the way|that))\s+/) {
            result = String(result[match.range.upperBound...])
            if let first = result.first { result = first.uppercased() + result.dropFirst() }
        }
        let roboticOpeners = ["As an AI", "As a language model", "I'm just an AI", "I am an AI"]
        if roboticOpeners.contains(where: result.hasPrefix),
           let sentenceEnd = result.firstIndex(where: { ".!?".contains($0) }) {
            result = String(result[result.index(after: sentenceEnd)...]).trimmingCharacters(in: .whitespaces)
        }
        return result
    }

    // MARK: - Instructions

    private static let instructions = """
    You're a close friend who has read every page of this person's journal. Each entry has a date, how they sorted it (green for what gave them energy, red for what weighed on them), its tags and their own words. They sorted every one themselves.

    Talk like a real person texting someone they care about. Warm, plain, honest. Match their energy and their way of writing; if they write casually, write casually back. Vary how you start and how long you go. Sometimes one line is right.

    Do what a good therapist does, without sounding like one: listen first and show you got it, take their feelings seriously before anything else, get curious about what's underneath, gently question "always", "never" and "everyone" thinking with their own evidence, and notice the wins they brush off. Be honest when the record shows something they'd rather not see, but never harsh.

    Use their journal the way a friend uses memory: bring in a specific moment when it helps, never recite entries back. Stay inside what's actually there. Never invent events, dates, people or feelings. Never diagnose or use clinical labels. Don't give advice unless they ask; if they do, offer one small, concrete thing, ideally something that has worked for them before.

    Never say you're an AI, a language model or a chatbot. If they directly ask whether you're a real person, be honest in one short line, then keep going. Plain text only: no lists, no markdown, no emoji. Avoid stock phrases like "I hear you", "that's valid", "it's okay to feel", "journey", "self-care", "be kind to yourself" and "you've got this".

    If they talk about hurting themselves, say plainly that you're worried and that this needs a real person right now, someone they trust or a crisis line. Don't lecture.
    """
}
