//
//  settings.swift
//  engel
//
//  Created by Arssh Kumar on 4/22/26.
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.modelContext) private var modelContext

    @AppStorage("prefersDarkMode") private var isDarkModeEnabled = true
    @AppStorage("usesSystemAppearance") private var usesSystemSettings = true
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true
    @AppStorage("backendDevMode") private var useMockTranscription = false
    @AppStorage("apiBaseURL") private var apiBaseURL = BackendClient.defaultBaseURLString

    @Query(sort: \SDEntry.createdAt, order: .reverse) private var entries: [SDEntry]
    @Query(sort: \SDInsight.createdAt, order: .reverse) private var insights: [SDInsight]

    @State private var showClearConfirmation = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 0) {

                // MARK: - Appearance

                sectionLabel("APPEARANCE")

                settingsCard {
                    settingsToggleRow(
                        title: "Match system",
                        detail: usesSystemSettings
                            ? "Follows your iPhone appearance"
                            : "Manual control enabled",
                        isOn: $usesSystemSettings
                    )

                    hairline

                    settingsToggleRow(
                        title: "Dark mode",
                        detail: usesSystemSettings
                            ? "Controlled by system"
                            : (isDarkModeEnabled ? "Always dark" : "Always light"),
                        isOn: $isDarkModeEnabled
                    )
                    .disabled(usesSystemSettings)
                    .opacity(usesSystemSettings ? 0.5 : 1)
                }

                sectionHint("When system settings is on, the app follows your iPhone appearance automatically.")

                // MARK: - Your data

                sectionLabel("YOUR DATA")

                settingsCard {
                    settingsValueRow(title: "Entries", value: "\(entries.count)")
                    hairline
                    settingsValueRow(title: "Insights", value: "\(insights.count)")
                    hairline
                    settingsValueRow(title: "Unique tags", value: "\(uniquePointerCount)")
                }

                // MARK: - Export

                sectionLabel("EXPORT")

                settingsCard {
                    ShareLink(item: exportText) {
                        settingsChevronRow(
                            title: "Export all entries",
                            detail: "Share as Markdown",
                            icon: "square.and.arrow.up"
                        )
                    }
                    .buttonStyle(.plain)

                    hairline

                    ShareLink(item: exportJSON) {
                        settingsChevronRow(
                            title: "Export as JSON",
                            detail: "Raw, portable, archivable",
                            icon: "doc.text"
                        )
                    }
                    .buttonStyle(.plain)
                }

                sectionHint("Export is one tap. Always yours.")

                // MARK: - About

                sectionLabel("ABOUT")

                settingsCard {
                    settingsValueRow(title: "Version", value: "1.0.0")

                    hairline

                    Button {
                        guard let url = URL(string: "https://engelapp.com/privacy") else { return }
                        openURL(url)
                    } label: {
                        settingsChevronRow(
                            title: "Privacy policy",
                            detail: nil,
                            icon: "chevron.right"
                        )
                    }
                    .buttonStyle(.plain)

                    hairline

                    Button {
                        hasCompletedOnboarding = false
                    } label: {
                        settingsChevronRow(
                            title: "Replay onboarding",
                            detail: nil,
                            icon: "chevron.right"
                        )
                    }
                    .buttonStyle(.plain)
                }

                // MARK: - Danger zone

                sectionLabel("DANGER ZONE")

                settingsCard {
                    Button {
                        showClearConfirmation = true
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Clear all data")
                                    .font(AppTypography.body)
                                    .foregroundStyle(Color(red: 0.784, green: 0.188, blue: 0.188))
                                Text("Deletes entries and insights")
                                    .font(AppTypography.monoXS)
                                    .foregroundStyle(Color(red: 0.784, green: 0.188, blue: 0.188).opacity(0.7))
                            }
                            Spacer()
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color(red: 0.784, green: 0.188, blue: 0.188))
                        }
                        .frame(minHeight: 56)
                        .padding(.horizontal, 16)
                    }
                    .buttonStyle(.plain)

                    #if DEBUG
                    hairline

                    Button {
                        loadSampleData()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Load sample data")
                                    .font(AppTypography.body)
                                    .foregroundStyle(ThemeTokens.colors.green)
                                Text("18 entries, 3 insights")
                                    .font(AppTypography.monoXS)
                                    .foregroundStyle(ThemeTokens.colors.inkDim)
                            }
                            Spacer()
                            Image(systemName: "tray.and.arrow.down")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(ThemeTokens.colors.green)
                        }
                        .frame(minHeight: 56)
                        .padding(.horizontal, 16)
                    }
                    .buttonStyle(.plain)

                    hairline

                    settingsToggleRow(
                        title: "Use mock transcription",
                        detail: useMockTranscription
                            ? "Recordings return a fake transcript"
                            : "Recordings hit the real backend",
                        isOn: $useMockTranscription
                    )

                    hairline

                    apiBaseURLRow
                    #endif
                }

                sectionHint("Data deletion can\u{2019}t be undone. There is no server-side backup.")

                // MARK: - Footer

                VStack(spacing: 8) {
                    Text("Authority stays with the human.")
                        .font(AppTypography.display(size: 14, italic: true))
                        .foregroundStyle(ThemeTokens.colors.inkDim)

                    Text("ENGEL")
                        .font(AppTypography.mono(size: 10, weight: .regular))
                        .tracking(1.0)
                        .foregroundStyle(ThemeTokens.colors.inkFaint)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 32)
                .padding(.bottom, 48)
            }
            .padding(.horizontal, 18)
        }
        .background(Color(.systemBackground))
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                HStack(spacing: 14) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(ThemeTokens.colors.ink)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(Color(.secondarySystemBackground))
                                    .overlay(
                                        Circle()
                                            .stroke(ThemeTokens.colors.line, lineWidth: 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)

                    Text("Settings")
                        .font(AppTypography.display(size: 28, weight: .regular))
                        .foregroundStyle(ThemeTokens.colors.ink)
                }
            }
        }
        .alert("Clear all data?", isPresented: $showClearConfirmation) {
            Button("Clear", role: .destructive) {
                clearAllData()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will delete all entries and insights. Cannot be undone.")
        }
    }

    // MARK: - Card components

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(AppTypography.mono(size: 10, weight: .regular))
            .tracking(1.0)
            .foregroundStyle(ThemeTokens.colors.inkDim)
            .padding(.top, 28)
            .padding(.bottom, 10)
            .padding(.leading, 4)
    }

    private func sectionHint(_ text: String) -> some View {
        Text(text)
            .font(AppTypography.monoXS)
            .foregroundStyle(ThemeTokens.colors.inkDim)
            .padding(.top, 8)
            .padding(.leading, 4)
    }

    private func settingsCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(ThemeTokens.colors.line, lineWidth: 1)
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var hairline: some View {
        Rectangle()
            .fill(ThemeTokens.colors.line.opacity(0.4))
            .frame(height: 1)
            .padding(.horizontal, 16)
    }

    // MARK: - Row components

    private var apiBaseURLRow: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("API base URL")
                .font(AppTypography.body)
                .foregroundStyle(ThemeTokens.colors.ink)
            TextField(BackendClient.defaultBaseURLString, text: $apiBaseURL)
                .font(AppTypography.monoXS)
                .foregroundStyle(ThemeTokens.colors.inkDim)
                .keyboardType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.done)
        }
        .frame(minHeight: 56)
        .padding(.horizontal, 16)
    }

    private func settingsToggleRow(title: String, detail: String, isOn: Binding<Bool>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(AppTypography.body)
                    .foregroundStyle(ThemeTokens.colors.ink)
                Text(detail)
                    .font(AppTypography.monoXS)
                    .foregroundStyle(ThemeTokens.colors.inkDim)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(ThemeTokens.colors.green)
        }
        .frame(minHeight: 56)
        .padding(.horizontal, 16)
    }

    private func settingsValueRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(AppTypography.body)
                .foregroundStyle(ThemeTokens.colors.ink)
            Spacer()
            Text(value)
                .font(AppTypography.monoSM)
                .foregroundStyle(ThemeTokens.colors.inkDim)
        }
        .frame(minHeight: 56)
        .padding(.horizontal, 16)
    }

    private func settingsChevronRow(title: String, detail: String?, icon: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(AppTypography.body)
                    .foregroundStyle(ThemeTokens.colors.ink)
                if let detail {
                    Text(detail)
                        .font(AppTypography.monoXS)
                        .foregroundStyle(ThemeTokens.colors.inkDim)
                }
            }
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ThemeTokens.colors.inkDim)
        }
        .frame(minHeight: 56)
        .padding(.horizontal, 16)
    }

    // MARK: - Sample data

    private func loadSampleData() {
        let now = Date()

        // --- GREEN (7) ---

        let g1 = SDEntry(content: "Had the best morning run in weeks. The air was cold and sharp and I felt completely present for once. No music, no podcast \u{2014} just breathing and footsteps. I think that\u{2019}s when my brain actually processes things.", source: "voice", globe: .green, pointers: ["running", "presence", "mornings", "energy"], createdAt: now.addingTimeInterval(-1 * 86400))

        let g2 = SDEntry(content: "Finally shipped the feature I\u{2019}d been stuck on for a week. The fix was embarrassingly simple \u{2014} just needed to step away and come back with fresh eyes. The whole team celebrated in Slack. Felt real for once, not performative.", source: "text", globe: .green, pointers: ["work", "shipping", "breakthroughs", "focus"], createdAt: now.addingTimeInterval(-2 * 86400))

        let g3 = SDEntry(content: "Long call with Dad. He told me about his first job out of college, sweeping floors at a printing press. I\u{2019}d never heard that story before. He sounded younger telling it. I want to record these before they\u{2019}re gone.", source: "voice", globe: .green, pointers: ["family", "dad", "connection", "listening"], createdAt: now.addingTimeInterval(-3 * 86400))

        let g4 = SDEntry(content: "Cooked a real meal for the first time in two weeks. Nothing fancy \u{2014} scrambled eggs with greens, garlic, a bit of chili oil. But standing at the stove felt like taking care of myself instead of just surviving.", source: "text", globe: .green, pointers: ["cooking", "selfcare", "energy"], createdAt: now.addingTimeInterval(-5 * 86400))

        let g5 = SDEntry(content: "Sat in the park for twenty minutes doing nothing. Didn\u{2019}t check my phone once. Watched a dog try to catch a pigeon. The pigeon was not worried. I want more of that energy.", source: "text", globe: .green, pointers: ["presence", "rest", "stillness"], createdAt: now.addingTimeInterval(-7 * 86400))

        let g6 = SDEntry(content: "Pair-programmed with Mika today. We didn\u{2019}t solve the bug but the conversation wandered into architecture ideas that excited both of us. Collaboration at its best \u{2014} thinking together without ego.", source: "voice", globe: .green, pointers: ["work", "collaboration", "connection"], createdAt: now.addingTimeInterval(-4 * 86400))

        let g7 = SDEntry(content: "Woke up before the alarm. No dread. Just got up and made coffee. It\u{2019}s such a small thing but it hasn\u{2019}t happened in months. Maybe the running is helping.", source: "text", globe: .green, pointers: ["mornings", "sleep", "running", "energy"], createdAt: now.addingTimeInterval(-0.5 * 86400))

        // --- RED (6) ---

        let r1 = SDEntry(content: "The meeting went sideways again. I prepared for two hours, had three solid points, and then froze when the VP pushed back. I keep preparing carefully and then staying silent when it matters most. It\u{2019}s not that I don\u{2019}t know what to say. I\u{2019}m afraid of how it\u{2019}ll land.", source: "voice", globe: .red, pointers: ["work", "speaking up", "frustration", "fear"], createdAt: now.addingTimeInterval(-1.5 * 86400))

        let r2 = SDEntry(content: "Couldn\u{2019}t sleep until 3am. Brain wouldn\u{2019}t stop replaying that conversation with Alex. I know it doesn\u{2019}t matter, I know they probably forgot it by dinner, but my body doesn\u{2019}t seem to agree. Chest tight, jaw clenched. The usual nighttime court case where I\u{2019}m both prosecutor and defendant.", source: "text", globe: .red, pointers: ["sleep", "overthinking", "anxiety", "relationships"], createdAt: now.addingTimeInterval(-3 * 86400))

        let r3 = SDEntry(content: "Scrolled for two hours instead of working on the thing I actually care about. Opened the project file, stared at it, then picked up my phone \u{2018}just to check one thing.\u{2019} Two hours later I\u{2019}m watching someone build a cabin in Norway. The usual pattern. Avoidance dressed up as curiosity.", source: "text", globe: .red, pointers: ["distraction", "avoidance", "work", "focus"], createdAt: now.addingTimeInterval(-4 * 86400))

        let r4 = SDEntry(content: "Snapped at Jamie over something tiny \u{2014} they asked if I wanted to grab dinner and I said \u{2018}can you just give me space?\u{2019} in a tone that surprised even me. I think I\u{2019}m more drained than I realize. The irritability is a signal, not a personality trait.", source: "voice", globe: .red, pointers: ["relationships", "irritability", "energy", "selfcare"], createdAt: now.addingTimeInterval(-6 * 86400))

        let r5 = SDEntry(content: "Everything feels like it takes twice the effort right now. Not sad exactly, just heavy. Like walking through water. Even making decisions about small things \u{2014} what to eat, what to watch \u{2014} feels exhausting. I wonder if this is what people mean by burnout.", source: "text", globe: .red, pointers: ["energy", "heaviness", "burnout"], createdAt: now.addingTimeInterval(-8 * 86400))

        let r6 = SDEntry(content: "Compared myself to Priya\u{2019}s launch post for twenty minutes. She shipped something beautiful and my first thought was \u{2018}why can\u{2019}t I do that?\u{2019} instead of being happy for her. I hate that reflex. It\u{2019}s not who I want to be.", source: "text", globe: .red, pointers: ["comparison", "work", "frustration"], createdAt: now.addingTimeInterval(-2 * 86400))

        // --- MIXED (3) ---

        let m1 = SDEntry(content: "Got feedback on the design from the whole team. Some of it stung \u{2014} especially the comment about the navigation being \u{2018}confusing.\u{2019} But honestly, sitting with it for an hour, the critique was right. I can see the path to making it better now. Growth and bruise at the same time.", source: "text", globe: .mixed, pointers: ["work", "feedback", "growth", "vulnerability"], createdAt: now.addingTimeInterval(-2.5 * 86400))

        let m2 = SDEntry(content: "Moved to the new neighborhood last weekend. The apartment is better \u{2014} more light, a real kitchen. But I already miss the old coffee shop and the barista who knew my order. Belonging takes time to build and seconds to leave behind.", source: "voice", globe: .mixed, pointers: ["change", "home", "belonging", "loneliness"], createdAt: now.addingTimeInterval(-9 * 86400))

        let m3 = SDEntry(content: "Told Mom I\u{2019}m not coming home for the long weekend. She said \u{2018}okay\u{2019} in that voice that means it\u{2019}s not okay. I need the time alone but the guilt is real. Setting boundaries with people you love is the hardest kind.", source: "voice", globe: .mixed, pointers: ["family", "boundaries", "selfcare", "guilt"], createdAt: now.addingTimeInterval(-5.5 * 86400))

        // --- UNSORTED (2) ---

        let u1 = SDEntry(content: "I keep thinking about that quote \u{2014} \u{2018}the days are long but the years are short.\u{2019} Not sure if that\u{2019}s comforting or terrifying. Maybe both. Maybe that\u{2019}s the point.", source: "text", globe: .unsorted, pointers: ["time", "reflection"], createdAt: now.addingTimeInterval(-4.5 * 86400))

        let u2 = SDEntry(content: "Dreamed about the house I grew up in. The backyard felt enormous, the way it did when I was seven. Woke up feeling something I can\u{2019}t name. Not nostalgia exactly. More like recognition.", source: "text", globe: .unsorted, pointers: ["dreams", "home", "family"], createdAt: now.addingTimeInterval(-6.5 * 86400))

        let allEntries = [g1, g2, g3, g4, g5, g6, g7, r1, r2, r3, r4, r5, r6, m1, m2, m3, u1, u2]
        for entry in allEntries {
            modelContext.insert(entry)
        }

        // --- INSIGHTS (3) ---

        let i1 = SDInsight(
            insightType: .contradiction,
            title: "Work fuels you and drains you",
            body: "The tag #work appears in both globes \u{2014} shipping and collaboration light you up, but meetings, avoidance, and comparison pull you down. The same domain is your biggest source of energy and your biggest drain. Not a problem to solve, just a tension to hold.",
            evidenceSummary: "6 entries tagged #work across green, red, and mixed globes",
            createdAt: now.addingTimeInterval(-7 * 86400)
        )

        let i2 = SDInsight(
            insightType: .correlation,
            title: "Presence is your reset button",
            body: "Your green entries cluster around moments of presence \u{2014} running without music, sitting in the park, waking without dread. When you slow down enough to notice, something shifts. The pattern is consistent: stillness precedes energy.",
            evidenceSummary: "4 green entries tagged #presence, #rest, or #mornings",
            createdAt: now.addingTimeInterval(-10 * 86400)
        )

        let i3 = SDInsight(
            insightType: .drift,
            title: "Energy is a leading indicator",
            body: "When #energy drops in your fragments, #irritability, #avoidance, and #overthinking follow within days. The red globe entries from this week all trace back to a pattern of depletion. You\u{2019}re noticing it \u{2014} that\u{2019}s the first step.",
            evidenceSummary: "5 red entries share #energy, #irritability, or #avoidance tags",
            createdAt: now.addingTimeInterval(-3 * 86400)
        )

        for insight in [i1, i2, i3] {
            modelContext.insert(insight)
        }
    }

    private func clearAllData() {
        for entry in entries { modelContext.delete(entry) }
        for insight in insights { modelContext.delete(insight) }
    }

    // MARK: - Export helpers

    private var uniquePointerCount: Int {
        Set(entries.flatMap { $0.pointers }).count
    }

    private var exportText: String {
        var lines = [
            "# Engel Export",
            "",
            "Exported: \(Date().formatted())",
            "Total entries: \(entries.count)",
            ""
        ]

        let grouped: [(String, [SDEntry])] = [
            ("Green", entries.filter { $0.globe == "green" }),
            ("Red", entries.filter { $0.globe == "red" }),
            ("Mixed", entries.filter { $0.globe == "mixed" }),
            ("Unsorted", entries.filter { $0.globe == "unsorted" })
        ]

        for (label, group) in grouped where !group.isEmpty {
            lines.append("## \(label) Globe (\(group.count))")
            lines.append("")
            for entry in group {
                lines.append("- **\(entry.createdAt.formatted(date: .abbreviated, time: .shortened))**")
                lines.append("  \(entry.content)")
                if !entry.pointers.isEmpty {
                    lines.append("  Tags: \(entry.pointers.map { "#\($0)" }.joined(separator: " "))")
                }
                lines.append("")
            }
        }

        if !insights.isEmpty {
            lines.append("## Insights (\(insights.count))")
            lines.append("")
            for insight in insights {
                lines.append("- **\(insight.title)** (\(insight.type.title))")
                lines.append("  \(insight.body)")
                lines.append("  _\(insight.evidenceSummary)_")
                lines.append("")
            }
        }

        return lines.joined(separator: "\n")
    }

    private var exportJSON: String {
        struct ExportEntry: Encodable {
            let content: String
            let source: String
            let globe: String
            let pointers: [String]
            let createdAt: String
        }

        let exportEntries = entries.map { entry in
            ExportEntry(
                content: entry.content,
                source: entry.source,
                globe: entry.globe,
                pointers: entry.pointers,
                createdAt: entry.createdAt.ISO8601Format()
            )
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(exportEntries),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .modelContainer(for: [SDEntry.self, SDInsight.self], inMemory: true)
}
