//
//  LedgerModels.swift
//  engel
//

import Foundation
import SwiftData

/// One Ask Your Ledger conversation, kept on the device so it can be reopened later.
@Model
final class LedgerConversation {
    var id: UUID = UUID()
    var title: String = "New Conversation"
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    /// Whether the support line has already been shown in this conversation.
    var hasShownSupportLine: Bool = false
    @Relationship(deleteRule: .cascade, inverse: \LedgerTurn.conversation)
    var turns: [LedgerTurn]? = []

    init(title: String = "New Conversation") {
        self.title = title
    }

    var orderedTurns: [LedgerTurn] {
        (turns ?? []).sorted { $0.createdAt < $1.createdAt }
    }
}

/// One message in a conversation, from the person or the ledger.
@Model
final class LedgerTurn {
    var id: UUID = UUID()
    var text: String = ""
    var isUser: Bool = false
    var createdAt: Date = Date.now
    /// For person turns: what the crisis check found. For a ledger notice, .serious means it
    /// carries the crisis card instead of an AI reply.
    var crisisLevelRaw: Int = 0
    /// For ledger turns: true when this reply carries the support line underneath.
    var showsSupportLine: Bool = false
    /// For ledger turns: a system notice (crisis card, unavailable, refused) rather than an answer.
    var isNotice: Bool = false
    var conversation: LedgerConversation?

    init(text: String, isUser: Bool, crisisLevel: CrisisLevel = .none, showsSupportLine: Bool = false, isNotice: Bool = false) {
        self.text = text
        self.isUser = isUser
        self.crisisLevelRaw = crisisLevel.rawValue
        self.showsSupportLine = showsSupportLine
        self.isNotice = isNotice
    }

    var crisisLevel: CrisisLevel { CrisisLevel(rawValue: crisisLevelRaw) ?? .none }
}

/// Something the ledger has learned about the person across conversations: people (by role),
/// recurring themes, what helps. Visible and deletable in Settings.
@Model
final class LedgerMemory {
    var id: UUID = UUID()
    var text: String = ""
    var createdAt: Date = Date.now

    init(text: String) {
        self.text = text
    }
}
