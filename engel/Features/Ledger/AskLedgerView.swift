//
//  AskLedgerView.swift
//  engel
//

import SwiftUI
import SwiftData

struct AskLedgerView: View {
    @Query(sort: \SDEntry.createdAt, order: .reverse) private var entries: [SDEntry]
    @State private var assistant = LedgerAssistant()
    @State private var question = ""
    @State private var messages: [LedgerMessage] = []
    @State private var isLoading = false
    @FocusState private var fieldFocus: Bool

    private let suggestionPrompts = [
        "What keeps showing up in red?",
        "What changed in the last two weeks?",
        "What do I write about most?",
    ]

    /// Set when Apple Intelligence can't run here; shown as a system state, not a ledger reply.
    private let unavailableReason = LedgerAssistant.unavailableReason

    private var showSuggestions: Bool {
        fieldFocus && messages.isEmpty
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    if messages.isEmpty {
                        emptyState
                            .transition(.opacity)
                    }

                    ForEach(messages) { message in
                        messageRow(message)
                            .id(message.id)
                            .transition(.asymmetric(
                                insertion: .move(edge: .bottom).combined(with: .opacity),
                                removal: .opacity
                            ))
                    }

                    if isLoading {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Reading the ledger")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .id("loading")
                        .transition(.opacity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .animation(.smooth, value: messages.count)
                .animation(.smooth, value: isLoading)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) {
                if let last = messages.last {
                    withAnimation(.smooth) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .onChange(of: isLoading) {
                if isLoading {
                    withAnimation(.smooth) {
                        proxy.scrollTo("loading", anchor: .bottom)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                if showSuggestions {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestionPrompts, id: \.self) { prompt in
                                Button(prompt) {
                                    question = prompt
                                    fieldFocus = false
                                    send()
                                }
                                .buttonStyle(.glass)
                                .buttonBorderShape(.capsule)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .scrollClipDisabled()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                composer
                    .padding(.horizontal, 16)
            }
            .padding(.bottom, 8)
            .animation(.smooth, value: showSuggestions)
        }
        .navigationTitle("Ask Your Ledger")
        // Load the model while they type the first question.
        .task { assistant.prewarm() }
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ask a question about your entries.")
                .font(.title3.weight(.semibold))
            Text("The ledger answers from what you have written. It does not advise, interpret, or comfort. It states what the data shows and stops.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let unavailableReason {
                Label(unavailableReason, systemImage: "exclamationmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            } else {
                Label("Runs on your iPhone. Nothing leaves it.", systemImage: "lock")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 4)
            }
        }
        .padding(.top, 24)
    }

    // MARK: - Message row

    @ViewBuilder
    private func messageRow(_ message: LedgerMessage) -> some View {
        if message.isUser {
            // The question: a quiet bubble on the right, like a chat app
            HStack {
                Spacer(minLength: 48)
                Text(message.text)
                    .font(.body)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.fill.tertiary, in: .rect(cornerRadius: 20))
            }
        } else if message.isSystemNotice {
            // System state, distinct from a real ledger response
            Label(message.text, systemImage: "exclamationmark.circle")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            // The answer: plain text, no bubble
            VStack(alignment: .leading, spacing: 6) {
                Text(message.text)
                    .font(.body)
                    .textSelection(.enabled)

                if message.citedCount > 0 {
                    Text("Based on \(message.citedCount) entries")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Composer

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Ask the ledger", text: $question, axis: .vertical)
                .font(.body)
                .focused($fieldFocus)
                .submitLabel(.send)
                .lineLimit(1...5)
                .onSubmit { send() }
                .padding(.leading, 16)
                .padding(.vertical, 12)

            Button("Send", systemImage: "arrow.up", action: send)
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .buttonStyle(.glassProminent)
                // The accent is the label color, so the label takes the background color for contrast.
                .foregroundStyle(Color(.systemBackground))
                .buttonBorderShape(.circle)
                .disabled(!canSend)
                .padding(6)
                .animation(.snappy, value: canSend)
        }
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 26))
    }

    private var canSend: Bool {
        !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    // MARK: - Send

    private func send() {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !isLoading else { return }

        let userMessage = LedgerMessage(text: q, isUser: true, citedCount: 0)
        messages.append(userMessage)
        question = ""
        isLoading = true

        // Flatten the models to plain values before the async call.
        let fragments = entries.map {
            LedgerAssistant.Fragment(date: $0.createdAt, globe: $0.globe, text: $0.content, tags: $0.pointers)
        }
        Task {
            let answer = await assistant.ask(q, fragments: fragments)
            messages.append(LedgerMessage(text: answer.text, isUser: false, citedCount: answer.citedCount))
            isLoading = false
        }
    }
}

// MARK: - Message model

struct LedgerMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let citedCount: Int

    /// A ledger reply that cites nothing is a system notice (unavailable, refused, failed), not an answer.
    var isSystemNotice: Bool { !isUser && citedCount == 0 }
}
