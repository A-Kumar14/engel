//
//  LedgerConversationView.swift
//  engel
//

import SwiftUI
import SwiftData

/// One Ask Your Ledger conversation. Saved on the device as it happens, so it can be reopened.
/// Every message goes through the crisis check before the model sees it.
struct LedgerConversationView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SDEntry.createdAt, order: .reverse) private var entries: [SDEntry]
    @Query(sort: \LedgerMemory.createdAt, order: .reverse) private var memories: [LedgerMemory]

    /// nil for a new conversation; created on the first message so empty chats aren't saved.
    @State private var conversation: LedgerConversation?
    @State private var assistant = LedgerAssistant()
    @State private var question = ""
    @State private var isLoading = false
    @FocusState private var isComposerFocused: Bool

    private let unavailableReason = LedgerAssistant.unavailableReason

    init(conversation: LedgerConversation?) {
        _conversation = State(initialValue: conversation)
    }

    private var turns: [LedgerTurn] { conversation?.orderedTurns ?? [] }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    if turns.isEmpty {
                        LedgerIntro(unavailableReason: unavailableReason)
                            .transition(.opacity)
                    }

                    ForEach(turns) { turn in
                        LedgerTurnRow(turn: turn)
                            .id(turn.id)
                            .transition(.asymmetric(
                                insertion: .move(edge: .bottom).combined(with: .opacity),
                                removal: .opacity
                            ))
                    }

                    if isLoading {
                        TypingIndicator()
                            .id("loading")
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .animation(.smooth, value: turns.count)
                .animation(.smooth, value: isLoading)
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                if let last = turns.last { proxy.scrollTo(last.id, anchor: .bottom) }
            }
            .onChange(of: turns.count) {
                if let last = turns.last {
                    withAnimation(.smooth) { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            .onChange(of: isLoading) {
                if isLoading {
                    withAnimation(.smooth) { proxy.scrollTo("loading", anchor: .bottom) }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                if turns.isEmpty && isComposerFocused {
                    LedgerSuggestions { prompt in
                        question = prompt
                        send()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                LedgerComposer(
                    question: $question,
                    isFocused: $isComposerFocused,
                    canSend: canSend,
                    onSend: send
                )
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 8)
            .animation(.smooth, value: turns.isEmpty && isComposerFocused)
        }
        .navigationTitle(conversation?.title ?? "New Conversation")
        .navigationBarTitleDisplayMode(.inline)
        // Load the model while they type the first message.
        .task { assistant.prewarm() }
        .onDisappear(perform: rememberConversation)
    }

    private var canSend: Bool {
        !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    // MARK: - Send

    private func send() {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isLoading else { return }
        question = ""

        let conversation = currentConversation()
        let earlierTurns = conversation.orderedTurns.map { LedgerAssistant.PastTurn(text: $0.text, isUser: $0.isUser) }
        let isFirstMessage = earlierTurns.isEmpty

        // Deterministic, on-device, before any model call.
        let crisis = CrisisCheck.level(of: text)
        append(LedgerTurn(text: text, isUser: true, crisisLevel: crisis), to: conversation)

        if crisis == .serious {
            // No model reply. A person-to-person message and a way to reach someone, then keep talking.
            append(LedgerTurn(text: Self.crisisMessage, isUser: false, crisisLevel: .serious, isNotice: true), to: conversation)
            conversation.hasShownSupportLine = true
            return
        }

        let fragments = entries.map {
            LedgerAssistant.Fragment(date: $0.createdAt, globe: $0.globe, text: $0.content, tags: $0.pointers)
        }
        let memoryNotes = memories.prefix(8).map(\.text)
        isLoading = true

        Task {
            let reply = await assistant.reply(
                to: text,
                crisis: crisis,
                fragments: fragments,
                memory: Array(memoryNotes),
                history: earlierTurns
            )
            // The support line shows once per conversation, under the first heavy-moment reply.
            let showsSupportLine = crisis == .heavy && !conversation.hasShownSupportLine
            if showsSupportLine { conversation.hasShownSupportLine = true }
            append(LedgerTurn(text: reply.text, isUser: false, showsSupportLine: showsSupportLine, isNotice: reply.isNotice), to: conversation)
            isLoading = false

            if isFirstMessage {
                conversation.title = await LedgerAssistant.title(forFirstMessage: text)
            }
        }
    }

    private func currentConversation() -> LedgerConversation {
        if let conversation { return conversation }
        let new = LedgerConversation()
        modelContext.insert(new)
        conversation = new
        return new
    }

    private func append(_ turn: LedgerTurn, to conversation: LedgerConversation) {
        turn.conversation = conversation
        modelContext.insert(turn)
        conversation.updatedAt = .now
    }

    /// When leaving, note anything worth remembering for next time. Skipped after a crisis.
    private func rememberConversation() {
        guard let conversation,
              !conversation.orderedTurns.contains(where: { $0.crisisLevel == .serious }) else { return }
        let pastTurns = conversation.orderedTurns
            .filter { !$0.isNotice }
            .map { LedgerAssistant.PastTurn(text: $0.text, isUser: $0.isUser) }
        let existing = memories.map(\.text)
        let context = modelContext
        Task {
            for note in await LedgerAssistant.memoryNotes(from: pastTurns, existing: existing) {
                context.insert(LedgerMemory(text: note))
            }
        }
    }

    private static let crisisMessage = """
    I\u{2019}m really glad you told me. What you\u{2019}re carrying sounds like too much to hold on your own right now, and you deserve to talk to a real person tonight. You can reach someone right now, any time, for free. I\u{2019}m still here too.
    """
}

// MARK: - Intro

/// What a new conversation shows before the first message.
struct LedgerIntro: View {
    let unavailableReason: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("What\u{2019}s on your mind?")
                .font(.title2.bold())
            Text("Talk it through. I\u{2019}ve read your journal, so you don\u{2019}t have to start from zero.")
                .font(.body)
                .foregroundStyle(.secondary)
            if let unavailableReason {
                Label(unavailableReason, systemImage: "exclamationmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            } else {
                Label("Stays on your iPhone. Nothing leaves it.", systemImage: "lock")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 4)
            }
        }
        .padding(.top, 24)
    }
}

// MARK: - Turn row

struct LedgerTurnRow: View {
    let turn: LedgerTurn

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if turn.isUser {
                // Their message: a quiet bubble on the right, like a chat app
                HStack {
                    Spacer(minLength: 48)
                    Text(turn.text)
                        .font(.body)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(.fill.tertiary, in: .rect(cornerRadius: 20))
                }
            } else {
                Text(turn.text)
                    .font(.body)
                    .foregroundStyle(turn.isNotice && turn.crisisLevel != .serious ? .secondary : .primary)
                    .textSelection(.enabled)

                if turn.crisisLevel == .serious {
                    CrisisCard(resource: .current)
                } else if turn.showsSupportLine {
                    SupportLine(resource: .current)
                }
            }
        }
    }
}

// MARK: - Crisis support

/// Shown instead of an AI reply when the crisis check finds clear danger.
struct CrisisCard: View {
    let resource: CrisisResource

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(resource.name, systemImage: "phone.fill")
                .font(.headline)

            HStack(spacing: 10) {
                if let callURL = resource.callURL, let number = resource.callNumber {
                    Link(destination: callURL) {
                        Label("Call \(number)", systemImage: "phone")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Color(.systemBackground))
                }
                if let textURL = resource.textURL, let number = resource.textNumber {
                    Link(destination: textURL) {
                        Label("Text \(number)", systemImage: "message")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                if let website = resource.website {
                    Link(destination: website) {
                        Label("Find a Line Near You", systemImage: "globe")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Color(.systemBackground))
                }
            }
            .controlSize(.large)
            .buttonBorderShape(.capsule)

            Text("Free and confidential. If you\u{2019}re in immediate danger, call your local emergency number.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.fill.quinary, in: .rect(cornerRadius: 22))
    }
}

/// One quiet line under a reply in a heavy moment. Shown once per conversation.
struct SupportLine: View {
    let resource: CrisisResource

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("If it\u{2019}s getting heavy, you can talk to someone right now.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            HStack(spacing: 16) {
                if let callURL = resource.callURL, let number = resource.callNumber {
                    Link("Call \(number)", destination: callURL)
                }
                if let textURL = resource.textURL, let number = resource.textNumber {
                    Link("Text \(number)", destination: textURL)
                }
                if let website = resource.website {
                    Link(resource.name, destination: website)
                }
            }
            .font(.footnote.weight(.semibold))
        }
        .padding(.top, 2)
    }
}

// MARK: - Typing

struct TypingIndicator: View {
    @State private var isAnimating = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(.secondary)
                    .frame(width: 7, height: 7)
                    .opacity(isAnimating ? 1 : 0.3)
                    .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(index) * 0.2), value: isAnimating)
            }
        }
        .padding(.vertical, 6)
        .onAppear { isAnimating = true }
        .accessibilityLabel("Writing a reply")
    }
}

// MARK: - Suggestions and composer

struct LedgerSuggestions: View {
    let onPick: (String) -> Void

    private let prompts = [
        "What keeps showing up in red?",
        "What\u{2019}s actually been helping me?",
        "Am I being too hard on myself?",
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(prompts, id: \.self) { prompt in
                    Button(prompt) { onPick(prompt) }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                }
            }
            .padding(.horizontal, 20)
        }
        .scrollClipDisabled()
    }
}

struct LedgerComposer: View {
    @Binding var question: String
    var isFocused: FocusState<Bool>.Binding
    let canSend: Bool
    let onSend: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Message", text: $question, axis: .vertical)
                .font(.body)
                .focused(isFocused)
                .submitLabel(.send)
                .lineLimit(1...6)
                .onSubmit(onSend)
                .padding(.leading, 16)
                .padding(.vertical, 12)

            Button("Send", systemImage: "arrow.up", action: onSend)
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
}
