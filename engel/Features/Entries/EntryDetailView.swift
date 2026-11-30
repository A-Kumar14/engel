//
//  EntryDetailView.swift
//  engel
//

import SwiftUI
import SwiftData

struct EntryDetailView: View {
    @Bindable var entry: SDEntry
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing = false
    @State private var editedContent: String
    @State private var editedGlobe: GlobeType
    @State private var editedPointers: Set<String>
    @State private var isAddingPointer = false
    @State private var newPointerText = ""
    @State private var showDeleteConfirmation = false

    init(entry: SDEntry) {
        self.entry = entry
        _editedContent = State(initialValue: entry.content)
        _editedGlobe = State(initialValue: entry.globeType)
        _editedPointers = State(initialValue: Set(entry.pointers))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(globeTint)
                        .frame(width: 8, height: 8)
                    Text(isEditing ? editedGlobe.title : entry.globeType.title)
                    Spacer()
                    Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                }
                .font(.footnote)
                .foregroundStyle(.secondary)

                if isEditing {
                    TextEditor(text: $editedContent)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 160)
                        .font(.body)
                        .padding(8)
                        .background(.fill.quinary, in: .rect(cornerRadius: 16))
                        .transition(.opacity)

                    Picker("Globe", selection: $editedGlobe.animation(.snappy)) {
                        Text("Green").tag(GlobeType.green)
                        Text("Mixed").tag(GlobeType.mixed)
                        Text("Red").tag(GlobeType.red)
                    }
                    .pickerStyle(.segmented)
                } else {
                    Text(entry.content)
                        .font(.title3)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity)
                }

                if isEditing || !entry.pointers.isEmpty {
                    pointersSection
                }

                Label("Captured via \(entry.source)", systemImage: entry.source == "voice" ? "mic" : "pencil")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 32)
            .animation(.smooth, value: isEditing)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .alert("Add tag", isPresented: $isAddingPointer) {
            TextField("Tag", text: $newPointerText)
                .textInputAutocapitalization(.never)
            Button("Add", action: commitNewPointer)
            Button("Cancel", role: .cancel) { newPointerText = "" }
        }
        .alert("Delete this entry?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                modelContext.delete(entry)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if isEditing {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark", action: cancelEdits)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", systemImage: "checkmark", action: saveEdits)
                    .buttonStyle(.glassProminent)
                    // The accent is the label color, so the label takes the background color for contrast.
                    .foregroundStyle(Color(.systemBackground))
            }
        } else {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done", systemImage: "xmark") { dismiss() }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu("More", systemImage: "ellipsis") {
                    Button("Edit", systemImage: "pencil") {
                        withAnimation(.smooth) { isEditing = true }
                    }
                    Button("Delete Entry", systemImage: "trash", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                }
            }
        }
    }

    // MARK: - Pointers

    private var pointersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pointers")
                .font(.headline)

            WrappingHStack(spacing: 8) {
                let pointerList = isEditing ? Array(editedPointers).sorted() : entry.pointers.sorted()
                ForEach(pointerList, id: \.self) { pointer in
                    if isEditing {
                        Button {
                            withAnimation(.snappy) { _ = editedPointers.remove(pointer) }
                        } label: {
                            Label("#\(pointer)", systemImage: "xmark")
                                .labelStyle(TrailingIconLabelStyle())
                        }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .controlSize(.small)
                        .accessibilityLabel("Remove \(pointer)")
                    } else {
                        Text("#\(pointer)")
                            .font(.subheadline)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.fill.tertiary, in: .capsule)
                    }
                }

                if isEditing {
                    Button("Add", systemImage: "plus") { isAddingPointer = true }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .controlSize(.small)
                }
            }
        }
    }

    // MARK: - Helpers

    private var globeTint: Color {
        let g = isEditing ? editedGlobe : entry.globeType
        switch g {
        case .green: return ThemeTokens.colors.green
        case .red: return ThemeTokens.colors.red
        case .mixed, .unsorted: return ThemeTokens.colors.inkDim
        }
    }

    private func commitNewPointer() {
        let tag = newPointerText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !tag.isEmpty {
            withAnimation(.snappy) { _ = editedPointers.insert(tag) }
        }
        newPointerText = ""
    }

    private func saveEdits() {
        entry.content = editedContent
        entry.globeType = editedGlobe
        entry.pointers = Array(editedPointers)
        withAnimation(.smooth) { isEditing = false }
    }

    private func cancelEdits() {
        editedContent = entry.content
        editedGlobe = entry.globeType
        editedPointers = Set(entry.pointers)
        withAnimation(.smooth) { isEditing = false }
    }
}

// MARK: - Trailing icon label

/// Title first, icon after, for removable tag buttons.
struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
                .imageScale(.small)
        }
    }
}

// MARK: - WrappingHStack (flow layout)

struct WrappingHStack: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(proposal: proposal, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func layout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
