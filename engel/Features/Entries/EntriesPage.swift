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

    private var isFiltering: Bool { globeFilter != nil || !searchText.isEmpty }

    var body: some View {
        List {
            ForEach(filteredEntries) { entry in
                Button {
                    selectedEntry = entry
                } label: {
                    EntryCard(entry: entry)
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .animation(.smooth, value: filteredEntries.map(\.id))
        .overlay {
            if filteredEntries.isEmpty {
                if isFiltering {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ContentUnavailableView(
                        "No entries yet",
                        systemImage: "tray",
                        description: Text("Fragments you write or record show up here.")
                    )
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search entries or tags")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Globe", selection: $globeFilter.animation(.smooth)) {
                        Text("All").tag(GlobeType?.none)
                        ForEach(GlobeType.allCases) { globe in
                            Text(globe.title).tag(GlobeType?.some(globe))
                        }
                    }
                } label: {
                    Label(
                        "Filter",
                        systemImage: globeFilter == nil
                            ? "line.3.horizontal.decrease"
                            : "line.3.horizontal.decrease.circle.fill"
                    )
                    .contentTransition(.symbolEffect(.replace))
                }
            }
        }
        .navigationSubtitle(globeFilter.map { "Showing \($0.title.lowercased())" } ?? "Your fragments, kept visible.")
    }
}
