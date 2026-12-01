//
//  AskLedgerView.swift
//  engel
//

import SwiftUI
import SwiftData

/// Ask Your Ledger's home: past conversations as a grid of cards, newest first, like Siri's
/// history. Search filters by title and text; the compose button starts a new conversation.
struct AskLedgerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LedgerConversation.updatedAt, order: .reverse) private var conversations: [LedgerConversation]

    @State private var searchText = ""
    @State private var visibleConversations: [LedgerConversation] = []
    @State private var isStartingNew = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(visibleConversations) { conversation in
                    NavigationLink(value: conversation) {
                        ConversationCard(
                            date: conversation.updatedAt,
                            title: conversation.title,
                            snippet: Self.snippet(for: conversation)
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            withAnimation(.smooth) { modelContext.delete(conversation) }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
            .animation(.smooth, value: visibleConversations.map(\.id))
        }
        .overlay {
            if visibleConversations.isEmpty {
                if searchText.isEmpty {
                    ContentUnavailableView {
                        Label("No Conversations Yet", systemImage: "text.bubble")
                    } description: {
                        Text("Talk through what\u{2019}s on your mind. Conversations stay on your iPhone.")
                    } actions: {
                        Button("Start a Conversation") { isStartingNew = true }
                            .buttonStyle(.borderedProminent)
                            .foregroundStyle(Color(.systemBackground))
                            .buttonBorderShape(.capsule)
                            .controlSize(.large)
                    }
                } else {
                    ContentUnavailableView.search(text: searchText)
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search conversations")
        .navigationTitle("Ask Your Ledger")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Conversation", systemImage: "square.and.pencil") { isStartingNew = true }
            }
        }
        .navigationDestination(for: LedgerConversation.self) { conversation in
            LedgerConversationView(conversation: conversation)
        }
        .navigationDestination(isPresented: $isStartingNew) {
            LedgerConversationView(conversation: nil)
        }
        .onChange(of: conversations, initial: true) { updateVisible() }
        .onChange(of: searchText) { updateVisible() }
    }

    private func updateVisible() {
        guard !searchText.isEmpty else {
            visibleConversations = conversations
            return
        }
        visibleConversations = conversations.filter { conversation in
            conversation.title.localizedStandardContains(searchText)
                || conversation.orderedTurns.contains { $0.text.localizedStandardContains(searchText) }
        }
    }

    /// The latest real reply, or their last message when there isn't one yet.
    private static func snippet(for conversation: LedgerConversation) -> String {
        let turns = conversation.orderedTurns
        let latest = turns.last { !$0.isUser && !$0.isNotice } ?? turns.last { $0.isUser }
        return latest?.text ?? ""
    }
}

// MARK: - Card

/// One past conversation: when, what it was about, and how it last left off.
struct ConversationCard: View {
    let date: Date
    let title: String
    let snippet: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Self.label(for: date))
                .font(.footnote)
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title3.bold())
                .lineLimit(3)
                .multilineTextAlignment(.leading)

            if !snippet.isEmpty {
                Text(snippet)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 180, alignment: .topLeading)
        .background(.fill.quinary, in: .rect(cornerRadius: 24))
        .contentShape(.rect(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }

    /// "Today", a weekday within the last week, otherwise a short date. Like Siri's history.
    private static func label(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        if let days = calendar.dateComponents([.day], from: date, to: .now).day, days < 7 {
            return date.formatted(.dateTime.weekday(.wide))
        }
        return date.formatted(date: .numeric, time: .omitted)
    }
}
