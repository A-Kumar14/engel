//
//  EntriesPage.swift
//  engel
//

import SwiftUI
import SwiftData

/// The Entries tab: search, globe filter chips and the fragment list.
struct EntriesPage: View {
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

    @Binding var searchText: String
    @Binding var globeFilter: GlobeType?
    @Binding var selectedEntry: SDEntry?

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
}
