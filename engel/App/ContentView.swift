//
//  ContentView.swift
//  engel
//
//  Created by Arssh Kumar on 4/21/26.
//

import SwiftUI
import SwiftData
// MARK: - ContentView

/// Root navigation shell. Owns cross-tab state and routes destinations; each tab is its own view.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \SDEntry.createdAt, order: .reverse) private var allEntries: [SDEntry]

    // State
    @State private var selectedTab: HomeTab = .home
    @State private var viewModel = HomeViewModel()
    @State private var navigationPath = NavigationPath()
    @State private var recordingManager = RecordingManager()
    @State private var recordingError: String?

    // Entries filtering
    @State private var searchText = ""
    @State private var globeFilter: GlobeType? = nil

    // Entry detail sheet
    @State private var selectedEntry: SDEntry?


    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack(alignment: .bottom) {
                ThemeTokens.colors.bg
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    topBar

                    Group {
                        switch selectedTab {
                        case .home, .ask:
                            // Ask is pushed as a navigation destination, never selected
                            // as a content tab — fall through to home as the resting state.
                            HomePage(
                                selectedTab: $selectedTab,
                                navigationPath: $navigationPath,
                                globeFilter: $globeFilter,
                                viewModel: viewModel,
                                recordingManager: recordingManager,
                                recordingError: recordingError,
                                onRecordTap: handleRecordTap
                            )
                        case .capture:
                            CapturePage(
                                viewModel: viewModel,
                                navigationPath: $navigationPath,
                                onRecordTap: handleRecordTap
                            )
                        case .entries:
                            EntriesPage(
                                searchText: $searchText,
                                globeFilter: $globeFilter,
                                selectedEntry: $selectedEntry
                            )
                        }
                    }
                }

                GlassNavBar(
                    selectedTab: $selectedTab,
                    navigationPath: $navigationPath,
                    globeFilter: $globeFilter,
                    searchText: $searchText
                )
                    .padding(.horizontal, 18)
                    .padding(.bottom, 16)
            }
            .navigationDestination(for: AppDestination.self) { destination in
                switch destination {
                case .settings:
                    SettingsView()
                case .sortVoice(let response):
                    SortView(
                        transcriptResponse: response,
                        source: "voice"
                    ) {
                        navigationPath = NavigationPath()
                    }
                case .sortText(let fragment):
                    SortView(
                        transcriptResponse: TranscriptResponse(
                            transcript: fragment,
                            suggestedGlobe: .unsorted,
                            suggestedPointers: [],
                            confidence: 0.0
                        ),
                        source: "text"
                    ) {
                        navigationPath = NavigationPath()
                        viewModel.draftEntry = ""
                    }
                case .pointerCloud:
                    PointerCloudView()
                case .globeDetail(let tone):
                    GlobeDetailView(tone: tone, navigationPath: $navigationPath) { entry in
                        selectedEntry = entry
                    }
                case .constellation:
                    ConstellationView()
                case .askLedger:
                    AskLedgerView()
                }
            }
        }
        .task {
            await viewModel.backfillTags(entries: allEntries, allEntries: allEntries, context: modelContext)
            await viewModel.backfillEmbeddings(entries: allEntries)
        }
        .sheet(item: $selectedEntry) { entry in
            NavigationStack {
                EntryDetailView(entry: entry)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Done") { selectedEntry = nil }
                        }
                    }
            }
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    if selectedTab == .home {
                        Text("Engel")
                            .font(AppTypography.display(size: 36, weight: .regular))
                            .kerning(-0.36)
                            .foregroundStyle(.primary)
                            .padding(.top, 20)

                        Text(headerSubtitle)
                            .font(AppTypography.monoXS)
                            .foregroundStyle(.secondary)
                            .padding(.top, 10)
                    } else {
                        Text(selectedTab.title)
                            .font(AppTypography.display(size: 24, weight: .light))
                            .foregroundStyle(.primary)

                        Text(headerSubtitle)
                            .font(AppTypography.monoXS)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Menu {
                    Button {
                        navigationPath.append(AppDestination.askLedger)
                    } label: {
                        Label("Ask your ledger", systemImage: "text.bubble")
                    }

                    Button {
                        navigationPath.append(AppDestination.constellation)
                    } label: {
                        Label("Constellation", systemImage: "sparkle")
                    }

                    Button {
                        navigationPath.append(AppDestination.pointerCloud)
                    } label: {
                        Label("Manage Tags", systemImage: "tag")
                    }

                    Button {
                        navigationPath.append(AppDestination.settings)
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ThemeTokens.colors.ink.opacity(0.8))
                }
                .buttonStyle(
                    OptionGlassButtonStyle(
                        strokeColor: ThemeTokens.colors.ink.opacity(0.3),
                        shadowColor: ThemeTokens.colors.ink.opacity(0.12)
                    )
                )
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 16)

            Divider()
        }
    }

    // MARK: - Recording logic

    private func handleRecordTap() {
        recordingError = nil

        switch recordingManager.state {
        case .idle, .permissionDenied, .failed:
            Task {
                let granted = await recordingManager.requestMicrophonePermission()
                if !granted {
                    recordingManager.state = .permissionDenied
                    recordingError = "Microphone access needed. Enable in Settings."
                    return
                }
                recordingManager.startRecording()
            }

        case .recording:
            guard let audioURL = recordingManager.stopRecording() else {
                recordingError = "Recording file not found."
                recordingManager.reset()
                return
            }
            recordingManager.state = .processing
            Task {
                defer {
                    try? FileManager.default.removeItem(at: audioURL)
                }
                do {
                    let response = try await viewModel.transcribeAudio(fileURL: audioURL)
                    recordingManager.reset()
                    navigationPath.append(AppDestination.sortVoice(response))
                } catch {
                    recordingManager.reset()
                    recordingError = "Couldn't process recording. Try again."
                }
            }

        case .processing, .done:
            break
        }
    }

    private var headerSubtitle: String {
        switch selectedTab {
        case .home, .ask: return ""
        case .capture: return "Write what's true. Sort it after."
        case .entries: return "Your fragments, kept visible."
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [SDEntry.self, SDInsight.self], inMemory: true)
}
