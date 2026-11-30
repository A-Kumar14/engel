//
//  ContentView.swift
//  engel
//
//  Created by Arssh Kumar on 4/21/26.
//

import SwiftUI
import SwiftData

// MARK: - Tab enum

private enum HomeTab: String, CaseIterable, Identifiable {
    case home
    case entries
    case capture   // visually the centre "+" — distinct from regular tabs
    case ask       // pushes AskLedger as a destination, not a content swap

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .capture: return "Write"
        case .entries: return "Entries"
        case .ask: return "Ask"
        }
    }

    var icon: String {
        switch self {
        case .home: return "circle.grid.2x2.fill"
        case .capture: return "plus"
        case .entries: return "tray.full"
        case .ask: return "text.bubble"
        }
    }
}

// MARK: - Globe tone (green / red only)

enum GlobeTone: String, Hashable {
    case green
    case red

    var storageKey: String { rawValue }

    var edge: Color {
        switch self {
        case .green: return ThemeTokens.colors.greenDeep
        case .red: return ThemeTokens.colors.redDeep
        }
    }

    var base: Color {
        switch self {
        case .green: return ThemeTokens.colors.green
        case .red: return ThemeTokens.colors.red
        }
    }

    var label: String {
        switch self {
        case .green: return "GREEN GLOBE"
        case .red: return "RED GLOBE"
        }
    }

    var hint: String {
        switch self {
        case .green: return "energy \u{00B7} wins \u{00B7} aliveness"
        case .red: return "friction \u{00B7} heaviness \u{00B7} stuck"
        }
    }

    var editorial: String {
        switch self {
        case .green: return "What held. What was worth the effort."
        case .red: return "What fell short. What cost you."
        }
    }
}

// MARK: - Navigation destinations

enum AppDestination: Hashable {
    case settings
    case sortVoice(TranscriptResponse)
    case sortText(fragment: String)
    case pointerCloud
    case globeDetail(GlobeTone)
    case constellation
    case askLedger
}

// MARK: - ContentView

struct ContentView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext

    // SwiftData queries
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
    @Query(
        filter: #Predicate<SDEntry> { entry in entry.globe == "mixed" },
        sort: \SDEntry.createdAt,
        order: .reverse
    ) private var mixedEntries: [SDEntry]
    @Query(
        filter: #Predicate<SDEntry> { entry in entry.globe == "unsorted" },
        sort: \SDEntry.createdAt,
        order: .reverse
    ) private var unsortedEntries: [SDEntry]
    @Query(sort: \SDInsight.createdAt, order: .reverse) private var existingInsights: [SDInsight]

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

    // MARK: - Computed

    private var greenCount: Int { greenEntries.count }
    private var redCount: Int { redEntries.count }
    private var mixedCount: Int { mixedEntries.count }
    private var unsortedCount: Int { unsortedEntries.count }

    private var filteredEntries: [SDEntry] {
        var result: [SDEntry] = {
            guard let globeFilter else { return allEntries }
            switch globeFilter {
            case .green: return greenEntries
            case .red: return redEntries
            case .mixed: return mixedEntries
            case .unsorted: return unsortedEntries
            }
        }()
        if !searchText.isEmpty {
            result = result.filter {
                $0.content.localizedCaseInsensitiveContains(searchText)
                || $0.pointers.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }
        return result
    }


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
                            homePage
                        case .capture:
                            capturePage
                        case .entries:
                            entriesPage
                        }
                    }
                }

                glassNavBar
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

    // MARK: - Home page

    private var homePage: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    homeGreeting
                        .padding(.top, 8)

                    // Two breathing fields, side by side
                    HStack(spacing: 20) {
                        EngelField(tone: .green, size: 160)
                            .onTapGesture {
                                navigationPath.append(AppDestination.globeDetail(.green))
                            }
                        EngelField(tone: .red, size: 160)
                            .onTapGesture {
                                navigationPath.append(AppDestination.globeDetail(.red))
                            }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)

                    // Counts in mono, green-ink + red-ink
                    countsRow
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 18)

                    // Noticing card (this week's insight)
                    if let insight = viewModel.currentInsight {
                        noticingCard(insight)
                            .padding(.top, 28)
                    }

                    // Sort queue row
                    if unsortedCount > 0 {
                        sortQueueRow
                            .padding(.top, viewModel.currentInsight == nil ? 28 : 14)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
            }

            Spacer(minLength: 0)

            VStack(spacing: 10) {
                Button { selectedTab = .capture } label: {
                    Text("WRITE")
                        .font(AppTypography.mono(size: 14, weight: .semibold))
                        .tracking(1.68)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(ThemeTokens.colors.bg)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(ThemeTokens.colors.ink)
                        )
                }
                .buttonStyle(.plain)

                recordButtonFull

                if let recordingError {
                    Text(recordingError)
                        .font(AppTypography.monoXS)
                        .foregroundStyle(ThemeTokens.colors.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 110)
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

    // MARK: - Greeting

    private var homeGreeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingLine1)
                .font(AppTypography.display(size: 26, weight: .light))
                .foregroundStyle(ThemeTokens.colors.ink)
            Text("What\u{2019}s true right now?")
                .font(AppTypography.display(size: 26, weight: .light, italic: true))
                .foregroundStyle(ThemeTokens.colors.inkDim)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var greetingLine1: String {
        if let days = daysQuiet {
            return "\(days) days quiet. That\u{2019}s fine."
        }
        return timeOfDayGreeting
    }

    private var timeOfDayGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Morning."
        case 12..<17: return "Afternoon."
        case 17..<22: return "Evening."
        default:      return "Late."
        }
    }

    /// Returns the days since the most recent entry if that gap is ≥ 3.
    /// nil means an entry exists within the last 3 days, or there are no entries.
    private var daysQuiet: Int? {
        guard let last = allEntries.first?.createdAt else { return nil }
        let days = Calendar.current.dateComponents([.day], from: last, to: Date()).day ?? 0
        return days >= 3 ? days : nil
    }

    // MARK: - Counts row

    private var countsRow: some View {
        HStack(spacing: 10) {
            Text("\(greenCount) green")
                .font(AppTypography.mono(size: 13, weight: .medium))
                .foregroundStyle(ThemeTokens.colors.greenInk)
            Text("\u{00B7}")
                .font(AppTypography.mono(size: 13, weight: .regular))
                .foregroundStyle(ThemeTokens.colors.inkFaint)
            Text("\(redCount) red")
                .font(AppTypography.mono(size: 13, weight: .medium))
                .foregroundStyle(ThemeTokens.colors.redInk)
        }
    }

    // MARK: - Noticing card

    private func noticingCard(_ insight: SDInsight) -> some View {
        Button {
            navigationPath.append(AppDestination.constellation)
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Text("NOTICING")
                    .font(AppTypography.mono(size: 10, weight: .medium))
                    .tracking(1.2)
                    .foregroundStyle(ThemeTokens.colors.inkFaint)

                Text(insight.title)
                    .font(AppTypography.display(size: 18, weight: .regular))
                    .foregroundStyle(ThemeTokens.colors.ink)
                    .lineSpacing(4)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(ThemeTokens.colors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(ThemeTokens.colors.line, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Sort queue row

    private var sortQueueRow: some View {
        Button {
            selectedTab = .entries
            globeFilter = .unsorted
        } label: {
            HStack(spacing: 12) {
                SoftPulsingDot()

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(unsortedCount) waiting to sort")
                        .font(AppTypography.mono(size: 13, weight: .medium))
                        .foregroundStyle(ThemeTokens.colors.ink)
                    Text("whenever you\u{2019}re ready \u{2014} no rush")
                        .font(AppTypography.mono(size: 11, weight: .regular))
                        .foregroundStyle(ThemeTokens.colors.inkFaint)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeTokens.colors.inkFaint)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(ThemeTokens.colors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(ThemeTokens.colors.line, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Full-width action buttons

    private var recordButtonFull: some View {
        Button {
            handleRecordTap()
        } label: {
            HStack(spacing: 10) {
                recordButtonLabel
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(ThemeTokens.colors.bg)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(isRecordingProcessing
                          ? ThemeTokens.colors.inkDim
                          : ThemeTokens.colors.ink)
            )
        }
        .buttonStyle(.plain)
        .disabled(isRecordingProcessing)
    }

    private var isRecordingProcessing: Bool {
        recordingManager.state == .processing
    }

    @ViewBuilder
    private var recordButtonLabel: some View {
        if case .recording(let seconds) = recordingManager.state {
            Image(systemName: "stop.fill")
                .font(.system(size: 17, weight: .medium))
            Text(formatTime(seconds))
                .font(AppTypography.mono(size: 14, weight: .semibold))
                .tracking(1.68)
        } else if isRecordingProcessing {
            ProgressView().tint(ThemeTokens.colors.bg)
            Text("PROCESSING")
                .font(AppTypography.mono(size: 14, weight: .semibold))
                .tracking(1.68)
        } else {
            Text("RECORD A FRAGMENT")
                .font(AppTypography.mono(size: 14, weight: .semibold))
                .tracking(1.68)
        }
    }

    // MARK: - Capture (Write) page

    private var capturePage: some View {
        ZStack(alignment: .bottom) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {

                    // Editorial prompt
                    Text("What\u{2019}s true right now?")
                        .font(AppTypography.display(size: 24, weight: .light))
                        .foregroundStyle(ThemeTokens.colors.ink)
                    .padding(.top, 22)
                    .padding(.horizontal, 22)

                    // Editor card
                    VStack(spacing: 0) {
                        TextEditor(text: $viewModel.draftEntry)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 220)
                            .font(AppTypography.body)
                            .foregroundStyle(ThemeTokens.colors.ink)
                            .overlay(alignment: .topLeading) {
                                if viewModel.draftEntry.isEmpty {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("A fragment. A feeling. A half-formed thought.")
                                            .font(AppTypography.body)
                                            .foregroundStyle(ThemeTokens.colors.inkFaint)
                                        Text("No one reads this but you.")
                                            .font(AppTypography.body)
                                            .foregroundStyle(ThemeTokens.colors.inkFaint)
                                    }
                                    .padding(.top, 8)
                                    .allowsHitTesting(false)
                                }
                            }

                        // Hairline + footer
                        Rectangle()
                            .fill(ThemeTokens.colors.line.opacity(0.4))
                            .frame(height: 1)

                        HStack {
                            Text("\(viewModel.draftEntry.count) characters")
                                .font(AppTypography.monoXS)
                                .foregroundStyle(ThemeTokens.colors.inkDim)

                            Spacer()

                            HStack(spacing: 5) {
                                Circle()
                                    .fill(viewModel.isOnline ? ThemeTokens.colors.green : ThemeTokens.colors.inkFaint)
                                    .frame(width: 6, height: 6)
                                Text(viewModel.isOnline ? "will sync" : "saved locally")
                                    .font(AppTypography.mono(size: 10, weight: .regular))
                                    .foregroundStyle(ThemeTokens.colors.inkDim)
                            }
                        }
                        .padding(.top, 10)
                    }
                    .padding(18)
                    .frame(minHeight: 260)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color(.secondarySystemBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(ThemeTokens.colors.line, lineWidth: 1)
                            )
                    )
                    .padding(.horizontal, 18)
                    .padding(.top, 18)

                    // Voice alternative row
                    Button {
                        handleRecordTap()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 17, weight: .medium))
                                .foregroundStyle(ThemeTokens.colors.ink)
                                .frame(width: 40, height: 40)
                                .background(
                                    Circle()
                                        .fill(ThemeTokens.colors.ink.opacity(0.08))
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Prefer your voice?")
                                    .font(AppTypography.mono(size: 13, weight: .medium))
                                    .foregroundStyle(ThemeTokens.colors.ink)
                                Text("Record instead \u{00B7} we\u{2019}ll transcribe it")
                                    .font(AppTypography.monoXS)
                                    .foregroundStyle(ThemeTokens.colors.inkDim)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(ThemeTokens.colors.inkDim)
                        }
                        .padding(14)
                        .frame(minHeight: 56)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(ThemeTokens.colors.line, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 18)
                    .padding(.top, 14)

                    // Reassurance
                    VStack(alignment: .leading, spacing: 2) {
                        Text("No prescriptions. No scoring.")
                            .font(AppTypography.display(size: 14, italic: true))
                            .foregroundStyle(ThemeTokens.colors.inkDim)
                        Text("Skip is always fine.")
                            .font(AppTypography.display(size: 14, italic: true))
                            .foregroundStyle(ThemeTokens.colors.inkDim)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 16)

                    // Spacer for bottom actions
                    Spacer(minLength: 240)
                }
            }

            // Sticky bottom actions
            VStack(spacing: 0) {
                // Fade gradient
                LinearGradient(
                    colors: [Color(.systemBackground).opacity(0), Color(.systemBackground)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 28)

                VStack(spacing: 8) {
                    // Primary save button
                    Button {
                        let content = viewModel.draftEntry.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !content.isEmpty else { return }
                        navigationPath.append(AppDestination.sortText(fragment: content))
                    } label: {
                        HStack(spacing: 8) {
                            Text("SAVE FRAGMENT")
                                .font(AppTypography.mono(size: 14, weight: .semibold))
                                .tracking(0.8)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(ThemeTokens.colors.bgElevated)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(hasDraftEntry ? ThemeTokens.colors.ink : ThemeTokens.colors.ink.opacity(0.25))
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!hasDraftEntry)

                    // Secondary stash button
                    Button {
                        let content = viewModel.draftEntry.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !content.isEmpty else { return }
                        let entry = SDEntry(
                            content: content,
                            source: "text",
                            globe: .unsorted,
                            needsTagging: true
                        )
                        modelContext.insert(entry)
                        viewModel.draftEntry = ""
                    } label: {
                        Text("Stash without sorting \u{00B7} skip is fine")
                            .font(AppTypography.mono(size: 12, weight: .regular))
                            .foregroundStyle(ThemeTokens.colors.inkDim)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .disabled(!hasDraftEntry)
                    .opacity(hasDraftEntry ? 1 : 0.4)
                }
                .padding(.top, 6)
                .padding(.horizontal, 18)
                .padding(.bottom, 90)
                .background(Color(.systemBackground))
            }
        }
        .task {
            await viewModel.pollHealth()
        }
    }

    // MARK: - Entries page

    private var entriesPage: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(ThemeTokens.colors.inkDim)

                TextField("Search entries or tags", text: $searchText)
                    .font(AppTypography.monoSM)
                    .textFieldStyle(.plain)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(ThemeTokens.colors.inkDim)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(.secondarySystemBackground))
            )
            .padding(.horizontal, 18)
            .padding(.top, 12)

            // Globe filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(label: "All", globe: nil)
                    filterChip(label: "Green", globe: .green, color: ThemeTokens.colors.green)
                    filterChip(label: "Red", globe: .red, color: ThemeTokens.colors.red)
                    filterChip(label: "Mixed", globe: .mixed, color: ThemeTokens.colors.inkDim)
                    filterChip(label: "Unsorted", globe: .unsorted, color: ThemeTokens.colors.inkDim)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            }

            // Entry list
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 12) {
                    if filteredEntries.isEmpty {
                        emptyCard(
                            title: globeFilter != nil || !searchText.isEmpty
                                ? "No matching entries"
                                : "No entries yet",
                            body: globeFilter != nil || !searchText.isEmpty
                                ? "Try adjusting your filters."
                                : "Use the Write tab or the home actions to create the first fragment."
                        )
                        .padding(.top, 8)
                    } else {
                        ForEach(filteredEntries) { entry in
                            Button {
                                selectedEntry = entry
                            } label: {
                                EntryCard(entry: entry)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 120)
            }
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

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }

    // MARK: - Filter chip

    private func filterChip(label: String, globe: GlobeType?, color: Color = ThemeTokens.colors.ink) -> some View {
        let isSelected = globeFilter == globe
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                globeFilter = globe
            }
        } label: {
            Text(label)
                .font(AppTypography.mono(size: 11, weight: .semibold))
                .tracking(0.4)
                .foregroundStyle(isSelected ? ThemeTokens.colors.bgElevated : ThemeTokens.colors.ink.opacity(0.7))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(
                    Capsule()
                        .fill(isSelected ? color : Color(.secondarySystemBackground))
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Glass nav bar  (4 tabs: home / entries / capture-centre / ask)

    private var glassNavBar: some View {
        HStack(spacing: 6) {
            regularNavButton(.home)
            regularNavButton(.entries)
            captureNavButton
            regularNavButton(.ask)
        }
        .padding(6)
        .background(
            Capsule()
                .fill(.ultraThinMaterial.opacity(0.88))
                .overlay(
                    Capsule()
                        .stroke(ThemeTokens.colors.line, lineWidth: 0.8)
                )
        )
        .shadow(color: ThemeTokens.colors.ink.opacity(0.08), radius: 18, y: 10)
    }

    private func regularNavButton(_ tab: HomeTab) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            switch tab {
            case .ask:
                // Ask is a navigation destination, never a content tab.
                navigationPath.append(AppDestination.askLedger)
            case .entries:
                if selectedTab == .entries {
                    globeFilter = nil
                    searchText = ""
                }
                selectedTab = .entries
            default:
                selectedTab = tab
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: tab.icon)
                    .font(.system(size: 16, weight: .semibold))

                if isSelected {
                    Text(tab.title)
                        .font(.system(size: 13, weight: .semibold))
                }
            }
            .foregroundStyle(isSelected ? navSelectedText : ThemeTokens.colors.ink.opacity(0.72))
            .padding(.horizontal, isSelected ? 14 : 12)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(isSelected ? navSelectedFill : .clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var captureNavButton: some View {
        Button {
            selectedTab = .capture
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(ThemeTokens.colors.bg)
                .frame(width: 52, height: 52)
                .background(
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [ThemeTokens.colors.greenGlow, ThemeTokens.colors.green],
                                center: UnitPoint(x: 0.35, y: 0.35),
                                startRadius: 2,
                                endRadius: 38
                            )
                        )
                )
                .shadow(color: ThemeTokens.colors.greenGlow.opacity(0.45), radius: 14, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func emptyCard(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(ThemeTokens.colors.ink.opacity(0.9))

            Text(body)
                .font(AppTypography.monoSM)
                .foregroundStyle(ThemeTokens.colors.inkDim)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
    }

    private var headerSubtitle: String {
        switch selectedTab {
        case .home, .ask: return ""
        case .capture: return "Write what's true. Sort it after."
        case .entries: return "Your fragments, kept visible."
        }
    }

    private var hasDraftEntry: Bool {
        !viewModel.draftEntry.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var navSelectedFill: Color {
        colorScheme == .dark ? ThemeTokens.colors.ink.opacity(0.12) : ThemeTokens.colors.ink.opacity(0.10)
    }

    private var navSelectedText: Color {
        ThemeTokens.colors.ink
    }

}

// MARK: - Globe Card

struct GlobeCard: View {
    let tone: GlobeType
    let count: Int
    let title: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                StaticGlobeView(tone: tone, count: count)
                    .frame(width: 108, height: 108)

                VStack(spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(count)")
                            .font(AppTypography.display(size: 26, weight: .regular))
                            .foregroundStyle(ThemeTokens.colors.ink)
                        Text(count == 1 ? "entry" : "entries")
                            .font(AppTypography.mono(size: 13, weight: .regular))
                            .foregroundStyle(ThemeTokens.colors.inkDim.opacity(0.75))
                    }

                    Text(title.uppercased())
                        .font(AppTypography.mono(size: 11, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(tone == .green
                                         ? ThemeTokens.colors.greenDeep
                                         : ThemeTokens.colors.redDeep)

                }
            }
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(.secondarySystemBackground).opacity(0.4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(ThemeTokens.colors.line, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Soft pulsing dot (amber halo) — for the sort queue row

struct SoftPulsingDot: View {
    @State private var pulse: CGFloat = 0

    var body: some View {
        ZStack {
            Circle()
                .fill(ThemeTokens.colors.amber.opacity(0.5 * (1 - pulse)))
                .frame(width: 8, height: 8)
                .scaleEffect(1 + 2.5 * pulse)

            Circle()
                .fill(ThemeTokens.colors.amber)
                .frame(width: 8, height: 8)
        }
        .frame(width: 28, height: 28)
        .onAppear {
            withAnimation(.easeOut(duration: 2.2).repeatForever(autoreverses: false)) {
                pulse = 1
            }
        }
    }
}

// MARK: - Static Globe View

struct StaticGlobeView: View {
    let tone: GlobeType
    let count: Int

    private var base: Color {
        tone == .green ? ThemeTokens.colors.green : ThemeTokens.colors.red
    }
    private var edge: Color {
        tone == .green ? ThemeTokens.colors.greenDeep : ThemeTokens.colors.redDeep
    }
    private var highlight: Color {
        tone == .green ? Color(hex: 0xBBF7D0) : Color(hex: 0xFECACA)
    }

    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        GlobeSphere(base: base, edge: edge, highlight: highlight, pulseScale: pulseScale)
            .onChange(of: count) {
                withAnimation(.easeOut(duration: 0.6)) { pulseScale = 1.04 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation(.easeOut(duration: 0.3)) { pulseScale = 1.0 }
                }
            }
    }
}

// MARK: - Globe Sphere (shared rendering)

private struct GlobeSphere: View {
    let base: Color
    let edge: Color
    let highlight: Color
    var pulseScale: CGFloat = 1.0

    @State private var rotationDegrees: Double = 0

    // 5 particles: (angle in radians, radius fraction, diameter, opacity)
    // Biased toward upper-left (negative angles)
    private let particles: [(angle: Double, radius: Double, size: CGFloat, opacity: Double)] = [
        (-1.2, 0.18, 2.5, 0.85),
        (-0.6, 0.28, 2.0, 0.70),
        (-1.8, 0.35, 1.5, 0.55),
        ( 0.4, 0.42, 1.5, 0.40),
        ( 1.6, 0.38, 1.0, 0.30),
    ]

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let radius = size * 0.5

            ZStack {
                // Outer halo
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [base.opacity(0.05), base.opacity(0.0)],
                            center: .center,
                            startRadius: radius * 0.96,
                            endRadius: radius * 1.24
                        )
                    )
                    .scaleEffect(1.3)

                // Main sphere gradient — 4 stops
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: highlight.opacity(0.95), location: 0.0),
                                .init(color: base, location: 0.25),
                                .init(color: edge, location: 0.65),
                                .init(color: Color.black, location: 1.0),
                            ],
                            center: UnitPoint(x: 0.35, y: 0.30),
                            startRadius: 1,
                            endRadius: radius * 0.78
                        )
                    )
                    .overlay(Circle().stroke(base.opacity(0.18), lineWidth: 0.5))

                // Specular highlight
                Ellipse()
                    .fill(Color.white.opacity(0.15))
                    .frame(width: size * 0.35, height: size * 0.25)
                    .blur(radius: size * 0.06)
                    .offset(x: -size * 0.14, y: -size * 0.18)

                // Rotating particle layer
                ZStack {
                    ForEach(0..<particles.count, id: \.self) { i in
                        let p = particles[i]
                        Circle()
                            .fill(Color.white.opacity(p.opacity))
                            .frame(width: p.size, height: p.size)
                            .offset(
                                x: cos(p.angle) * radius * p.radius,
                                y: sin(p.angle) * radius * p.radius
                            )
                    }
                }
                .rotationEffect(.degrees(rotationDegrees))
            }
            .scaleEffect(pulseScale)
            .frame(width: size, height: size)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .onAppear {
            withAnimation(.linear(duration: 70).repeatForever(autoreverses: false)) {
                rotationDegrees = 360
            }
        }
    }
}

// MARK: - Button styles

private struct OptionGlassButtonStyle: ButtonStyle {
    let strokeColor: Color
    let shadowColor: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .opacity(0.4)
                    .overlay(
                        Rectangle()
                            .stroke(strokeColor, lineWidth: 0.5)
                    )
            )
            .clipShape(Capsule())
            .shadow(color: shadowColor, radius: 10, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

struct FilledCapsuleButtonStyle: ButtonStyle {
    let fillColor: Color
    let textColor: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(textColor)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(fillColor)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.85), value: configuration.isPressed)
    }
}

// MARK: - Entry card

private struct EntryCard: View {
    let entry: SDEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(entry.globeType.title.uppercased())
                    .font(AppTypography.caption)
                    .tracking(1.2)
                    .foregroundStyle(tintColor.opacity(0.88))

                Spacer()

                Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(AppTypography.caption)
                    .foregroundStyle(.tertiary)
            }

            Text(entry.content)
                .font(AppTypography.body)
                .foregroundStyle(.primary.opacity(0.92))
                .lineLimit(4)
                .multilineTextAlignment(.leading)

            if !entry.pointers.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(entry.pointers, id: \.self) { pointer in
                            Text("#\(pointer)")
                                .font(AppTypography.caption)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(.primary.opacity(0.08))
                                )
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private var tintColor: Color {
        switch entry.globeType {
        case .green: return ThemeTokens.colors.green
        case .red: return ThemeTokens.colors.red
        case .mixed, .unsorted: return ThemeTokens.colors.inkDim
        }
    }
}

// MARK: - Pointer Cloud View

struct PointerCloudView: View {
    @Query(sort: \SDEntry.createdAt, order: .reverse) private var entries: [SDEntry]
    @Environment(\.modelContext) private var modelContext

    @State private var cachedPointerCounts: [(tag: String, count: Int)] = []
    @State private var cachedCountMap: [String: Int] = [:]

    private var cacheToken: String {
        // Cheap token: updates when entries or their pointer counts change.
        let pointerTotal = entries.reduce(0) { $0 + $1.pointers.count }
        let latest = entries.first?.createdAt.timeIntervalSince1970 ?? 0
        return "\(entries.count)-\(pointerTotal)-\(Int(latest))"
    }

    private func rebuildCache() {
        var counts: [String: Int] = [:]
        for entry in entries {
            for pointer in entry.pointers {
                counts[pointer, default: 0] += 1
            }
        }
        cachedCountMap = counts
        cachedPointerCounts = counts
            .map { (tag: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                Text("All tags across your entries. Tap to remove a tag from every entry that uses it.")
                    .font(AppTypography.monoXS)
                    .foregroundStyle(ThemeTokens.colors.inkDim)

                if cachedPointerCounts.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No tags yet")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(ThemeTokens.colors.ink.opacity(0.9))

                        Text("Tags are added during the Sort step after capturing a fragment.")
                            .font(AppTypography.monoSM)
                            .foregroundStyle(ThemeTokens.colors.inkDim)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 110), spacing: 10)],
                        alignment: .leading,
                        spacing: 10
                    ) {
                        ForEach(cachedPointerCounts, id: \.tag) { item in
                            pointerBubble(tag: item.tag, count: item.count)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 24)
            .padding(.bottom, 48)
        }
        .navigationTitle("Tags")
        .navigationBarTitleDisplayMode(.large)
        .task(id: cacheToken) {
            rebuildCache()
        }
        .alert("Remove tag?", isPresented: $showDeleteAlert, presenting: tagToDelete) { tag in
            Button("Remove from all entries", role: .destructive) {
                removeTag(tag)
            }
            Button("Cancel", role: .cancel) {}
        } message: { tag in
            Text("This will remove #\(tag) from \(cachedCountMap[tag, default: 0]) entries.")
        }
    }

    @State private var tagToDelete: String?
    @State private var showDeleteAlert = false

    private func pointerBubble(tag: String, count: Int) -> some View {
        Button {
            tagToDelete = tag
            showDeleteAlert = true
        } label: {
            HStack(spacing: 6) {
                Text("#\(tag)")
                    .font(AppTypography.mono(size: 12, weight: .medium))
                Text("\(count)")
                    .font(AppTypography.mono(size: 10, weight: .regular))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(Color(.secondarySystemBackground))
            )
        }
        .buttonStyle(.plain)
    }

    private func removeTag(_ tag: String) {
        for entry in entries where entry.pointers.contains(tag) {
            entry.pointers.removeAll { $0 == tag }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [SDEntry.self, SDInsight.self], inMemory: true)
}
