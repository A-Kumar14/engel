//
//  LedgerMemoryView.swift
//  engel
//

import SwiftUI
import SwiftData

/// Everything the ledger has noted across conversations. Visible, deletable, never hidden.
struct LedgerMemoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LedgerMemory.createdAt, order: .reverse) private var memories: [LedgerMemory]
    @State private var showClearConfirmation = false

    var body: some View {
        List {
            Section {
                ForEach(memories) { memory in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(memory.text)
                        Text(memory.createdAt, format: .dateTime.month(.abbreviated).day())
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .onDelete { offsets in
                    for index in offsets { modelContext.delete(memories[index]) }
                }
            } footer: {
                if !memories.isEmpty {
                    Text("Noted after conversations so you don\u{2019}t have to repeat yourself. Swipe to delete anything you don\u{2019}t want kept.")
                }
            }
        }
        .overlay {
            if memories.isEmpty {
                ContentUnavailableView(
                    "Nothing Remembered Yet",
                    systemImage: "brain",
                    description: Text("After a conversation, the ledger notes people, themes and what helps, so it doesn\u{2019}t start from zero next time.")
                )
            }
        }
        .navigationTitle("What the Ledger Remembers")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !memories.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear All", role: .destructive) { showClearConfirmation = true }
                }
            }
        }
        .alert("Clear everything the ledger remembers?", isPresented: $showClearConfirmation) {
            Button("Clear", role: .destructive) {
                for memory in memories { modelContext.delete(memory) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}
