//
//  HomePage.swift
//  engel
//

import SwiftUI
import SwiftData

/// The home tab: the prompt, the two globes as quiet tiles, what's waiting to sort,
/// this week's noticing, and the capture actions.
struct HomePage: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \SDEntry.createdAt, order: .reverse) private var allEntries: [SDEntry]
    @Query(
        filter: #Predicate<SDEntry> { entry in entry.globe == "green" },
        sort: \SDEntry.createdAt,
        order: .reverse
    ) private var greenEntries: [SDEntry]
    @Query(
        filter: #Predicate<SDEntry> { entry in entry.globe == "red" },
        sort: \SDEntry.createdAt,
        order: .reverse
    ) private var redEntries: [SDEntry]
    @Query(filter: #Predicate<SDEntry> { entry in entry.globe == "unsorted" })
    private var unsortedEntries: [SDEntry]
    @Query(sort: \SDInsight.createdAt, order: .reverse) private var existingInsights: [SDInsight]

    @Binding var selectedTab: HomeTab
    @Binding var isWriting: Bool
    @Binding var navigationPath: NavigationPath
    @Binding var globeFilter: GlobeType?
    let viewModel: HomeViewModel
    let recordingManager: RecordingManager
    let recordingError: String?
    /// Shared with the globe detail destination for the zoom transition.
    let transitionNamespace: Namespace.ID
    let onRecordTap: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                HomeGreeting(lastEntryDate: allEntries.first?.createdAt)

                HStack(spacing: 12) {
                    GlobeTile(
                        tone: .green,
                        count: greenEntries.count,
                        latestText: greenEntries.first?.content,
                        transitionNamespace: transitionNamespace
                    ) {
                        navigationPath.append(AppDestination.globeDetail(.green))
                    }
                    GlobeTile(
                        tone: .red,
                        count: redEntries.count,
                        latestText: redEntries.first?.content,
                        transitionNamespace: transitionNamespace
                    ) {
                        navigationPath.append(AppDestination.globeDetail(.red))
                    }
                }

                VStack(spacing: 12) {
                    if unsortedEntries.count > 0 {
                        SortQueueRow(count: unsortedEntries.count) {
                            globeFilter = .unsorted
                            selectedTab = .entries
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    if let insightTitle = viewModel.currentInsight?.title {
                        NoticingCard(title: insightTitle) {
                            navigationPath.append(AppDestination.constellation)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.smooth, value: unsortedEntries.count > 0)
                .animation(.smooth, value: viewModel.currentInsight?.title)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        // Actions sit in the safe area so scrolled content never slides under them.
        .safeAreaInset(edge: .bottom) {
            HomeActions(
                recordingState: recordingManager.state,
                recordingError: recordingError,
                onWrite: { isWriting = true },
                onRecord: onRecordTap
            )
        }
        .task {
            await viewModel.pollHealth()
        }
        .task {
            await viewModel.generateInsight(
                entries: allEntries,
                insights: existingInsights,
                context: modelContext
            )
        }
    }
}

// MARK: - Greeting

/// "Evening." over the standing question. Mentions a quiet stretch without judging it.
struct HomeGreeting: View {
    let lastEntryDate: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(firstLine)
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("What\u{2019}s true right now?")
                .font(.title.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var firstLine: String {
        if let lastEntryDate {
            let days = Calendar.current.dateComponents([.day], from: lastEntryDate, to: .now).day ?? 0
            if days >= 3 { return "\(days) days quiet. That\u{2019}s fine." }
        }
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12:  return "Morning."
        case 12..<17: return "Afternoon."
        case 17..<22: return "Evening."
        default:      return "Late."
        }
    }
}

// MARK: - Globe tile

/// One globe as a quiet tile: a signal dot, the count, and the latest fragment.
/// Tapping zooms into the globe.
struct GlobeTile: View {
    let tone: GlobeTone
    let count: Int
    let latestText: String?
    let transitionNamespace: Namespace.ID
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(tone.color)
                        .frame(width: 8, height: 8)
                    Text(tone.name)
                        .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }

                Text(count, format: .number)
                    .font(.title.bold())
                    .contentTransition(.numericText(value: Double(count)))
                    .animation(.snappy, value: count)

                Text(latestText ?? "Nothing here yet")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.fill.quinary, in: .rect(cornerRadius: 22))
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .matchedTransitionSource(id: tone, in: transitionNamespace)
        .accessibilityLabel("\(tone.label), \(count) fragments")
        .accessibilityHint("Opens the \(tone.name.lowercased()) globe")
    }
}

// MARK: - Sort queue

struct SortQueueRow: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "tray.and.arrow.down")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(count) waiting to sort")
                        .font(.body)
                        .contentTransition(.numericText(value: Double(count)))
                    Text("Whenever you\u{2019}re ready")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(.fill.quinary, in: .rect(cornerRadius: 22))
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: count)
    }
}

// MARK: - Noticing

struct NoticingCard: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Label("Noticing", systemImage: "sparkle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.body)
                    .multilineTextAlignment(.leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.fill.quinary, in: .rect(cornerRadius: 22))
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Actions

/// The floating capture row: Write is the one prominent action, Record sits beside it.
struct HomeActions: View {
    let recordingState: RecordingState
    let recordingError: String?
    let onWrite: () -> Void
    let onRecord: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            if let recordingError {
                Text(recordingError)
                    .font(.footnote)
                    .foregroundStyle(ThemeTokens.colors.red)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }

            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    Button(action: onWrite) {
                        Label("Write", systemImage: "square.and.pencil")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    // The accent is the label color, so the label takes the background color for contrast.
                    .foregroundStyle(Color(.systemBackground))

                    RecordButton(state: recordingState, action: onRecord)
                }
                .controlSize(.large)
                .buttonBorderShape(.capsule)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .animation(.smooth, value: recordingError)
    }
}
