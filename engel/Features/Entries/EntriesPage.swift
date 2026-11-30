//
//  EntriesPage.swift
//  engel
//

import SwiftUI
import SwiftData

/// The Entries tab: system search, a globe filter menu, and the fragment list.
struct EntriesPage: View {
    @Binding var searchText: String
    @Binding var globeFilter: GlobeType?
    @Binding var selectedEntry: SDEntry?

    var body: some View {
        // Rebuilt with a new query when the filter changes; the id keeps list state per filter.
        EntriesList(globe: globeFilter, searchText: searchText) { entry in
            selectedEntry = entry
        }
        .id(globeFilter)
        .searchable(text: $searchText, prompt: "Search entries or tags")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                EntriesFilterMenu(globeFilter: $globeFilter)
            }
        }
        .navigationSubtitle(globeFilter.map { "Showing \($0.title.lowercased())" } ?? "Your fragments, kept visible.")
    }
}

// MARK: - Filter menu

struct EntriesFilterMenu: View {
    @Binding var globeFilter: GlobeType?

    var body: some View {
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

// MARK: - List

/// Fragments for one globe (or all). The globe filter runs in the store query; the text
/// search runs only when the query results or the search text change, not on every render.
struct EntriesList: View {
    @Query private var entries: [SDEntry]
    let searchText: String
    let onSelect: (SDEntry) -> Void
    private let isFiltered: Bool

    @State private var visibleEntries: [SDEntry] = []

    init(globe: GlobeType?, searchText: String, onSelect: @escaping (SDEntry) -> Void) {
        self.searchText = searchText
        self.onSelect = onSelect
        self.isFiltered = globe != nil
        if let key = globe?.rawValue {
            _entries = Query(
                filter: #Predicate<SDEntry> { $0.globe == key },
                sort: \SDEntry.createdAt,
                order: .reverse
            )
        } else {
            _entries = Query(sort: \SDEntry.createdAt, order: .reverse)
        }
    }

    var body: some View {
        List(visibleEntries) { entry in
            Button {
                onSelect(entry)
            } label: {
                EntryCard(entry: entry)
            }
            .buttonStyle(.plain)
        }
        .listStyle(.plain)
        .animation(.smooth, value: visibleEntries)
        .overlay {
            if visibleEntries.isEmpty {
                if isFiltered || !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ContentUnavailableView(
                        "No Entries Yet",
                        systemImage: "tray",
                        description: Text("Fragments you write or record show up here.")
                    )
                }
            }
        }
        .onChange(of: entries, initial: true) { updateVisible() }
        .onChange(of: searchText) { updateVisible() }
    }

    private func updateVisible() {
        guard !searchText.isEmpty else {
            visibleEntries = entries
            return
        }
        visibleEntries = entries.filter {
            $0.content.localizedStandardContains(searchText)
            || $0.pointers.contains { $0.localizedStandardContains(searchText) }
        }
    }
}
