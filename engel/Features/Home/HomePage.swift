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
    let onRecordTap: () -> Void

    private var greenCount: Int { greenEntries.count }
    private var redCount: Int { redEntries.count }
    private var unsortedCount: Int { unsortedEntries.count }

    var body: some View {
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
            onRecordTap()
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

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
}
