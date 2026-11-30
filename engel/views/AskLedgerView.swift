//
//  AskLedgerView.swift
//  engel
//

import SwiftUI

struct AskLedgerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = HomeViewModel()
    @State private var question = ""
    @State private var messages: [LedgerMessage] = []
    @State private var isLoading = false
    @FocusState private var fieldFocus: Bool

    private let suggestionPrompts = [
        "What keeps showing up in red?",
        "What changed in the last two weeks?",
        "What do I write about most?",
    ]

    // Matches the catch-branch string in HomeViewModel.askLedger so the UI can
    // render it as a distinct system state rather than a real ledger response.
    private static let unreachableMessage = "The ledger is unreachable right now. Try again later."

    private var showSuggestions: Bool {
        fieldFocus && messages.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        if messages.isEmpty {
                            emptyState
                        }

                        ForEach(messages) { message in
                            messageRow(message)
                                .id(message.id)
                        }

                        if isLoading {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .tint(ThemeTokens.colors.inkDim)
                                Text("Reading the ledger.")
                                    .font(.system(size: 12, weight: .regular))
                                    .foregroundStyle(ThemeTokens.colors.inkDim)
                            }
                            .padding(.horizontal, 18)
                            .id("loading")
                        }
                    }
                    .padding(.top, 20)
                }
                .onChange(of: messages.count) {
                    if let last = messages.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
                .onChange(of: isLoading) {
                    if isLoading {
                        withAnimation {
                            proxy.scrollTo("loading", anchor: .bottom)
                        }
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
                if showSuggestions {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(suggestionPrompts, id: \.self) { prompt in
                            suggestionPill(prompt)
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
                inputCard
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .animation(.bouncy, value: showSuggestions)
        }
        .background(Color(.systemBackground))
        .navigationBarHidden(true)
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 14) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ThemeTokens.colors.ink)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color(.secondarySystemBackground))
                            .overlay(
                                Circle()
                                    .stroke(ThemeTokens.colors.line, lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)

            Text("Ask your ledger")
                .font(AppTypography.display(size: 28, weight: .regular))
                .foregroundStyle(ThemeTokens.colors.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ask a question about your entries.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ThemeTokens.colors.ink)

            Text("The ledger answers from what you have written. It does not advise, interpret, or comfort. It states what the data shows and stops.")
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(ThemeTokens.colors.inkDim)
                .lineSpacing(4)
        }
        .padding(.horizontal, 18)
    }

    // MARK: - Message row

    @ViewBuilder
    private func messageRow(_ message: LedgerMessage) -> some View {
        if message.isUser {
            // User message — right aligned
            HStack {
                Spacer(minLength: 60)
                Text(message.text)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ThemeTokens.colors.bgElevated)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(ThemeTokens.colors.ink)
                    )
            }
            .padding(.horizontal, 18)
        } else if message.text == Self.unreachableMessage {
            // System state — distinct from a real ledger response
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "exclamationmark.circle")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(ThemeTokens.colors.inkDim)
                Text(message.text)
                    .font(.system(size: 13).italic())
                    .foregroundStyle(ThemeTokens.colors.inkDim)
                    .lineSpacing(4)
            }
            .padding(.horizontal, 18)
        } else {
            // Ledger response — left aligned
            VStack(alignment: .leading, spacing: 6) {
                Text(message.text)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(ThemeTokens.colors.ink)
                    .lineSpacing(5)

                if message.citedCount > 0 {
                    Text("Based on \(message.citedCount) entries.")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(ThemeTokens.colors.inkFaint)
                }
            }
            .padding(.horizontal, 18)
        }
    }

    // MARK: - Input card

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Ask the ledger", text: $question, axis: .vertical)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(ThemeTokens.colors.ink)
                .textFieldStyle(.plain)
                .focused($fieldFocus)
                .submitLabel(.send)
                .lineLimit(1...4)
                .onSubmit { send() }

            HStack {
                Spacer()
                Button {
                    send()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(canSend ? ThemeTokens.colors.bgElevated : ThemeTokens.colors.inkDim)
                        .frame(width: 30, height: 30)
                        .background(
                            Circle().fill(canSend ? ThemeTokens.colors.ink : ThemeTokens.colors.ink.opacity(0.08))
                        )
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .animation(.snappy, value: canSend)
            }
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(ThemeTokens.colors.line.opacity(0.6), lineWidth: 1)
        )
    }

    // MARK: - Suggestion pill

    private func suggestionPill(_ text: String) -> some View {
        Button {
            question = text
            fieldFocus = false
            send()
        } label: {
            Text(text)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(ThemeTokens.colors.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(ThemeTokens.colors.line.opacity(0.6), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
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

        Task {
            let response = await viewModel.askLedger(question: q)
            messages.append(response)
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
}
