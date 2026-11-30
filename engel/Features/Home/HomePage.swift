//
//  HomePage.swift
//  engel
//

import SwiftUI
import SwiftData

/// The home tab: greeting, the two fields, counts, this week's noticing card and the sort queue.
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
    @Query(
        filter: #Predicate<SDEntry> { entry in entry.globe == "unsorted" },
        sort: \SDEntry.createdAt,
        order: .reverse
    ) private var unsortedEntries: [SDEntry]
    @Query(sort: \SDInsight.createdAt, order: .reverse) private var existingInsights: [SDInsight]

    @Binding var selectedTab: HomeTab
    @Binding var navigationPath: NavigationPath
    @Binding var globeFilter: GlobeType?
    let viewModel: HomeViewModel
    let recordingManager: RecordingManager
    let recordingError: String?
    /// Shared with the globe detail destination for the zoom transition.
    let transitionNamespace: Namespace.ID
    let onRecordTap: () -> Void

    private var greenCount: Int { greenEntries.count }
    private var redCount: Int { redEntries.count }
    private var unsortedCount: Int { unsortedEntries.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                homeGreeting

                // Two breathing fields, side by side. Each zooms into its globe.
                HStack(spacing: 20) {
                    globeField(.green)
                    globeField(.red)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 32)

                countsRow
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 16)

                VStack(spacing: 12) {
                    if let insight = viewModel.currentInsight {
                        noticingCard(insight)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    if unsortedCount > 0 {
                        sortQueueRow
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.top, 28)
                .animation(.smooth, value: unsortedCount > 0)
                .animation(.smooth, value: viewModel.currentInsight?.id)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        // Actions sit in the safe area so scrolled content never slides under them.
        .safeAreaInset(edge: .bottom) {
            actions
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

    // MARK: - Globes

    private func globeField(_ tone: GlobeTone) -> some View {
        Button {
            navigationPath.append(AppDestination.globeDetail(tone))
        } label: {
            EngelField(tone: tone == .green ? .green : .red, size: 160)
        }
        .buttonStyle(.plain)
        .matchedTransitionSource(id: tone, in: transitionNamespace)
        .accessibilityLabel(tone == .green ? "Green globe" : "Red globe")
    }

    // MARK: - Greeting

    private var homeGreeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingLine1)
                .font(.title2.bold())
                .foregroundStyle(ThemeTokens.colors.ink)
            Text("What\u{2019}s true right now?")
                .font(.title2)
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
                .foregroundStyle(ThemeTokens.colors.greenInk)
                .contentTransition(.numericText(value: Double(greenCount)))
            Text("\u{00B7}")
                .foregroundStyle(ThemeTokens.colors.inkFaint)
            Text("\(redCount) red")
                .foregroundStyle(ThemeTokens.colors.redInk)
                .contentTransition(.numericText(value: Double(redCount)))
        }
        .font(.subheadline.weight(.medium))
        .animation(.snappy, value: greenCount)
        .animation(.snappy, value: redCount)
    }

    // MARK: - Cards

    private func noticingCard(_ insight: SDInsight) -> some View {
        Button {
            navigationPath.append(AppDestination.constellation)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text("Noticing")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(insight.title)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(.fill.quinary, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    private var sortQueueRow: some View {
        Button {
            globeFilter = .unsorted
            selectedTab = .entries
        } label: {
            HStack(spacing: 12) {
                SoftPulsingDot()

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(unsortedCount) waiting to sort")
                        .font(.body)
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText(value: Double(unsortedCount)))
                    Text("Whenever you\u{2019}re ready")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(.fill.quinary, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private var actions: some View {
        VStack(spacing: 10) {
            if let recordingError {
                Text(recordingError)
                    .font(.footnote)
                    .foregroundStyle(ThemeTokens.colors.red)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }

            HStack(spacing: 10) {
                Button {
                    selectedTab = .capture
                } label: {
                    Label("Write", systemImage: "square.and.pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)

                RecordButton(state: recordingManager.state, action: onRecordTap)
            }
            .controlSize(.large)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .animation(.smooth, value: recordingError)
    }
}
