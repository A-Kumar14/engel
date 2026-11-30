//
//  CapturePage.swift
//  engel
//

import SwiftUI
import SwiftData

/// The Write tab: free-text editor, voice alternative, save-and-sort or stash.
struct CapturePage: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var viewModel: HomeViewModel
    @Binding var navigationPath: NavigationPath
    let onRecordTap: () -> Void

    var body: some View {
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
                        onRecordTap()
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

    private var hasDraftEntry: Bool {
        !viewModel.draftEntry.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
