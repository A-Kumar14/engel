//
//  ContentView.swift
//  engel
//
//  Created by Arssh Kumar on 4/21/26.
//

import SwiftUI
import SwiftData

// MARK: - ContentView

/// Root shell: a system tab view (Liquid Glass tab bar) with one navigation stack per tab.
/// Owns cross-tab state and routes destinations; each tab is its own view.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \SDEntry.createdAt, order: .reverse) private var allEntries: [SDEntry]

    // State
    @State private var selectedTab: HomeTab = .home
    @State private var viewModel = HomeViewModel()
    @State private var homePath = NavigationPath()
    @State private var writePath = NavigationPath()
    @State private var isWriting = false
    @State private var recordingManager = RecordingManager()
    @State private var recordingError: String?

    // Entries filtering
    @State private var searchText = ""
    @State private var globeFilter: GlobeType? = nil

    // Entry detail sheet
    @State private var selectedEntry: SDEntry?

    @Namespace private var globeTransition

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "circle.grid.2x2", value: HomeTab.home) {
                NavigationStack(path: $homePath) {
                    HomePage(
                        selectedTab: $selectedTab,
                        isWriting: $isWriting,
                        navigationPath: $homePath,
                        globeFilter: $globeFilter,
                        viewModel: viewModel,
                        recordingManager: recordingManager,
                        recordingError: recordingError,
                        transitionNamespace: globeTransition,
                        onRecordTap: handleRecordTap
                    )
                    .navigationTitle("Engel")
                    .toolbar { homeToolbar }
                    .navigationDestination(for: AppDestination.self) { destination(for: $0, path: $homePath) }
                }
            }

            Tab("Entries", systemImage: "tray.full", value: HomeTab.entries) {
                NavigationStack {
                    EntriesPage(
                        searchText: $searchText,
                        globeFilter: $globeFilter,
                        selectedEntry: $selectedEntry
                    )
                    .navigationTitle("Entries")
                }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .task {
            await viewModel.backfillTags(entries: allEntries, allEntries: allEntries, context: modelContext)
            await viewModel.backfillEmbeddings(entries: allEntries)
        }
        // Writing is an action, not a place, so it opens as a sheet rather than a tab
        // (HIG tab-bars: "Use a tab bar to support navigation, not to provide actions").
        .sheet(isPresented: $isWriting, onDismiss: { writePath = NavigationPath() }) {
            NavigationStack(path: $writePath) {
                CapturePage(
                    viewModel: viewModel,
                    navigationPath: $writePath,
                    recordingManager: recordingManager,
                    onRecordTap: handleRecordTap
                )
                .navigationTitle("New Fragment")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        // Closing keeps the draft; it lives on the view model, not the sheet.
                        Button("Close", systemImage: "xmark") { isWriting = false }
                    }
                }
                .navigationDestination(for: AppDestination.self) { destination(for: $0, path: $writePath) }
            }
        }
        .sheet(item: $selectedEntry) { entry in
            NavigationStack {
                EntryDetailView(entry: entry)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var homeToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Ask Your Ledger", systemImage: "text.bubble") {
                homePath.append(AppDestination.askLedger)
            }
        }

        ToolbarSpacer(.fixed, placement: .topBarTrailing)

        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                Button("Constellation", systemImage: "sparkle") {
                    homePath.append(AppDestination.constellation)
                }
                Button("Manage Tags", systemImage: "tag") {
                    homePath.append(AppDestination.pointerCloud)
                }
                Divider()
                Button("Settings", systemImage: "gearshape") {
                    homePath.append(AppDestination.settings)
                }
            }
        }
    }

    // MARK: - Destinations

    @ViewBuilder
    private func destination(for destination: AppDestination, path: Binding<NavigationPath>) -> some View {
        switch destination {
        case .settings:
            SettingsView()
        case .sortVoice(let response):
            SortView(transcriptResponse: response, source: "voice") {
                finishSorting(path: path)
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
                viewModel.draftEntry = ""
                finishSorting(path: path)
            }
        case .pointerCloud:
            PointerCloudView()
        case .globeDetail(let tone):
            GlobeDetailView(tone: tone) {
                isWriting = true
            } onSelect: { entry in
                selectedEntry = entry
            }
            .navigationTransition(.zoom(sourceID: tone, in: globeTransition))
        case .constellation:
            ConstellationView()
        case .askLedger:
            AskLedgerView()
        }
    }

    /// Ends a sort: closes the Write sheet if it's open, otherwise pops back to the root.
    private func finishSorting(path: Binding<NavigationPath>) {
        if isWriting {
            isWriting = false
        } else {
            path.wrappedValue = NavigationPath()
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
                    // Sort wherever the recording started: in the Write sheet or on Home.
                    if isWriting {
                        writePath.append(AppDestination.sortVoice(response))
                    } else {
                        homePath.append(AppDestination.sortVoice(response))
                    }
                } catch let error as OnDeviceTranscriber.TranscriptionError {
                    recordingManager.reset()
                    recordingError = error.errorDescription
                } catch {
                    recordingManager.reset()
                    recordingError = "Couldn\u{2019}t transcribe that. Try again."
                }
            }

        case .processing, .done:
            break
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [SDEntry.self, SDInsight.self, LedgerConversation.self, LedgerTurn.self, LedgerMemory.self], inMemory: true)
}
