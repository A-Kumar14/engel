//
//  CapturePage.swift
//  engel
//

import SwiftUI
import SwiftData

/// The Write sheet: a plain full-height editor with a glass action bar, like a chat composer.
/// Save sorts the fragment; Stash keeps it unsorted; Record captures voice instead.
struct CapturePage: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var viewModel: HomeViewModel
    @Binding var navigationPath: NavigationPath
    let recordingManager: RecordingManager
    let onRecordTap: () -> Void

    @FocusState private var isEditorFocused: Bool

    private var trimmedDraft: String {
        viewModel.draftEntry.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasDraftEntry: Bool { !trimmedDraft.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TextEditor(text: $viewModel.draftEntry)
                    .focused($isEditorFocused)
                    .scrollContentBackground(.hidden)
                    .scrollDisabled(true)
                    .frame(minHeight: 280)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .overlay(alignment: .topLeading) {
                        if viewModel.draftEntry.isEmpty {
                            Text("A fragment, a feeling, a half-formed thought. No one reads this but you.")
                                .font(.body)
                                .foregroundStyle(.tertiary)
                                // Match TextEditor's text container inset so the placeholder sits under the caret.
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }

                HStack {
                    Text("\(viewModel.draftEntry.count) characters")
                        .contentTransition(.numericText(value: Double(viewModel.draftEntry.count)))
                    Spacer()
                    Text("No scoring. Skip is always fine.")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .animation(.snappy, value: viewModel.draftEntry.count)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .scrollDismissesKeyboard(.interactively)
        // The sheet opens to write, so the keyboard comes up with it.
        .defaultFocus($isEditorFocused, true)
        .safeAreaInset(edge: .bottom) {
            actionBar
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isEditorFocused = false }
            }
        }
        .task {
            await viewModel.pollHealth()
        }
    }

    // MARK: - Action bar

    private var actionBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                RecordButton(state: recordingManager.state, action: onRecordTap)
                    .fixedSize()

                Spacer(minLength: 0)

                Button("Stash", action: stash)
                    .buttonStyle(.glass)
                    .disabled(!hasDraftEntry)

                Button {
                    isEditorFocused = false
                    navigationPath.append(AppDestination.sortText(fragment: trimmedDraft))
                } label: {
                    Label("Save", systemImage: "arrow.up")
                }
                .buttonStyle(.glassProminent)
                // The accent is the label color, so the label takes the background color for contrast.
                .foregroundStyle(Color(.systemBackground))
                .disabled(!hasDraftEntry)
            }
            .controlSize(.large)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .animation(.smooth, value: hasDraftEntry)
    }

    /// Saves the fragment unsorted. The examen sorts it later.
    private func stash() {
        guard hasDraftEntry else { return }
        let entry = SDEntry(
            content: trimmedDraft,
            source: "text",
            globe: .unsorted,
            needsTagging: true
        )
        modelContext.insert(entry)
        withAnimation(.smooth) {
            viewModel.draftEntry = ""
        }
    }
}
