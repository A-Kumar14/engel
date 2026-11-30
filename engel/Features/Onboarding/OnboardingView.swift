//
//  OnboardingView.swift
//  engel
//

import SwiftUI

struct OnboardingView: View {
    let onComplete: () -> Void
    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                welcomePage.tag(0)
                loopPage.tag(1)
                philosophyPage.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            bottomBar
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
        }
    }

    // MARK: - Pages

    private var welcomePage: some View {
        VStack(spacing: 32) {
            Spacer()

            // The two globes, as the plain signal dots used across the app
            HStack(spacing: 14) {
                Circle().fill(ThemeTokens.colors.green)
                Circle().fill(ThemeTokens.colors.red)
            }
            .frame(width: 92, height: 39)
            .accessibilityHidden(true)

            VStack(spacing: 14) {
                Text("Engel")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.primary)

                Text("A green globe for what gives you energy.\nA red globe for what weighs you down.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 32)
    }

    private var loopPage: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 28) {
                loopStep(icon: "mic.fill", title: "Capture", detail: "Speak or write a fragment")
                loopStep(icon: "arrow.left.arrow.right", title: "Sort", detail: "Place it in a globe")
                loopStep(icon: "number", title: "Tag", detail: "Add pointers to find it later")
                loopStep(icon: "sparkles", title: "Notice", detail: "See one pattern per week")
            }

            VStack(spacing: 8) {
                Text("The Daily Loop")
                    .font(.title.bold())
                    .foregroundStyle(.primary)

                Text("Capture first. Meaning comes later.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 32)
    }

    private var philosophyPage: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 20) {
                principleRow("No streaks, no scores")
                principleRow("No advice, no diagnoses")
                principleRow("Skip is always valid")
                principleRow("Export in one tap")
                principleRow("You stay in control")
            }

            VStack(spacing: 8) {
                Text("Your Space, Your Rules")
                    .font(.title.bold())
                    .foregroundStyle(.primary)

                Text("We notice patterns.\nWe never prescribe.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                if page > 0 {
                    Button("Back", systemImage: "chevron.left") {
                        withAnimation(.smooth) { page -= 1 }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .transition(.scale.combined(with: .opacity))
                }

                Button {
                    if page < 2 {
                        withAnimation(.smooth) { page += 1 }
                    } else {
                        onComplete()
                    }
                } label: {
                    Text(page < 2 ? "Continue" : "Get Started")
                        .contentTransition(.opacity)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                // The accent is the label color, so the label takes the background color for contrast.
                .foregroundStyle(Color(.systemBackground))
            }
            .controlSize(.large)
            .buttonBorderShape(.capsule)
        }
        .animation(.smooth, value: page)
    }

    // MARK: - Components

    private func loopStep(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(width: 36, height: 36)
                .background(
                    Circle().fill(.fill.tertiary)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    private func principleRow(_ text: String) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(.tertiary)
                .frame(width: 6, height: 6)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)

            Spacer()
        }
    }
}
