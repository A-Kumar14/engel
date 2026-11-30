# design-pass.md

Engel is functionally complete. This document is the design pass: replacing or tightening the UI on screens that work but don't look good. It is organized into checkpoints. Do them in order. Each has a clear done condition. Do not move to the next checkpoint until the current one builds with zero warnings and is verified visually.

## Rules for this pass

- This is a **design pass only**. Do not change behavior, data models, networking, or business logic. If a change would alter what the app does (not just how it looks), stop and flag it.
- Reference components are pasted inline below. They come from the SwiftUX component library. Adapt them to Engel's existing types, fonts (Fraunces display + JetBrains Mono via `AppTypography`), and color palette. Do **not** introduce the SwiftUX sample colors (green/yellow accent, blue action states) unless they already match Engel.
- Keep Engel's existing typography system. Every place a reference uses `.font(.system(...))`, map it to the equivalent `AppTypography` helper (`display`, `mono`) so the visual identity holds. This is the single most important constraint — do not let SF Pro leak in.
- Build with zero source warnings after every checkpoint. The `appintentsmetadataprocessor` notice is environmental and does not count.
- Read the target file fully before editing. Do not guess at existing structure.

---

## Checkpoint D1 — Ask Your Ledger input UI

**Why:** The current AskLedgerView uses the system font for its title and has a plain input bar. The suggestion chips and input field can be replaced with a cleaner, animated version adapted from the SwiftUX `InputWithActionSuggestions` component.

**What to keep from Engel:**
- The existing `askLedger()` call and message/response state. Do not rewire the chat logic.
- The existing offline degradation behavior ("The ledger is unreachable right now").
- The "Ask a question about your entries / The ledger answers from what you have written..." intro copy and the three existing suggestion prompts ("What keeps showing up in red?", "What changed in the last two weeks?", "What do I write about most?").

**What to take from the reference:**
- The `safeAreaInset(edge: .bottom)` input layout.
- The `fieldFocus` / `isFocused` driven suggestion chip animation (chips stack vertically above the field when focused, collapse when not).
- The `.regularMaterial` rounded input card with a hairline border.
- The send button style (`SendMessageButton`) — circular, fills when message is non-empty.

**What to strip from the reference:**
- The `DeepSearch` and `Think` action buttons. Engel's ledger has no modes. Remove both buttons and the `isDeepSearchEnabled` / `isThinking` state.
- The `ContentUnavailableView` placeholder — Engel already has its own intro/empty state. Keep Engel's.
- All SwiftUX blue accent colors. The send button active state should use Engel's foreground color (black/near-black), not blue.

**Typography mapping:**
- Title "Ask your ledger" → `AppTypography` display weight (currently it's SF Pro bold — this is the bug). Match the other screen headers.
- Input placeholder, suggestion chips, message text → `AppTypography.mono`.

**Reference component (`InputWithActionSuggestions`):**

```swift
import SwiftUI

struct InputWithActionSuggestions: View {
    @State private var message: String = ""
    @State private var isDeepSearchEnabled: Bool = false
    @State private var isThinking: Bool = false
    @State private var isFocused = false
    @FocusState private var fieldFocus: Bool
    @State private var suggestions: [SuggestionItem] = [
        SuggestionItem(text: "Silver haired samurai", icon: .init(systemName: "wand.and.rays.inverse")),
        SuggestionItem(text: "Recommend the best comedy show"),
        SuggestionItem(text: "Top video games of 2025")
    ]
    var body: some View {
        ScrollView {
            ContentUnavailableView("Start your chat", systemImage: "message")
        }
        .safeAreaInset(edge: .bottom) {
            VStack(alignment: .leading, spacing: 12, content: {
                if fieldFocus {
                    ZStack(alignment: .bottom) {
                        let layout = isFocused ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(ZStackLayout(alignment: .bottomLeading))
                        layout {
                            ForEach(suggestions, id: \.id) { suggestion in
                                suggestionPill(text: suggestion.text, icon: suggestion.icon)
                                    .onTapGesture {
                                        withAnimation(.easeOut) {
                                            message = suggestion.text
                                            fieldFocus = false
                                        }
                                    }
                            }
                        }
                    }
                    .animation(.bouncy, value: isFocused)
                    .transition(.opacity.combined(with: .identity))
                }
                inputField()
            })
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
    }

    @ViewBuilder
    private func inputField() -> some View {
        VStack(alignment: .leading, spacing: 16) {
            TextField("Ask anything", text: $message)
                .font(.system(.headline, weight: .regular))
                .foregroundStyle(.primary)
                .focused($fieldFocus)
                .onChange(of: fieldFocus) { _ , newValue in
                    withAnimation(.easeOut) { isFocused = newValue }
                }
            HStack {
                // DeepSearch + Think buttons — STRIP THESE FOR ENGEL
                Spacer()
                Button(action: {
                    fieldFocus = false
                    message = ""
                }, label: {
                    Image(systemName: "arrow.up")
                })
                .buttonStyle(SendMessageButton(isActive: !message.isEmpty))
                .disabled(message.isEmpty)
            }
        }
        .padding(12)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(.gray.opacity(0.15), lineWidth: 1)
        }
    }

    @ViewBuilder
    private func suggestionPill(text: String, icon: Image? = nil) -> some View {
        HStack(spacing: 4) {
            icon.font(.system(.footnote, weight: .regular))
            Text(text).font(.system(.subheadline, weight: .regular))
        }
        .foregroundStyle(.primary)
        .padding(10)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.gray.opacity(0.1), lineWidth: 1)
        }
    }
}

private struct SendMessageButton: ButtonStyle {
    var isActive: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, weight: .medium))
            .foregroundStyle(isActive ? .white : .gray)
            .padding(8)
            .background(isActive ? .black : .gray.opacity(0.1))
            .clipShape(Circle())
            .animation(.snappy, value: isActive)
    }
}

private struct SuggestionItem: Identifiable {
    var id = UUID()
    var text: String
    var icon: Image? = nil
}
```

**Done when:**
- AskLedgerView title renders in Fraunces, matching other screen headers.
- The three existing Engel prompts appear as suggestion chips; tapping one fills the input.
- Chips animate in/out on focus.
- Send button fills with Engel's foreground color when the field is non-empty, fires the existing `askLedger()` call.
- Offline behavior unchanged.
- No SF Pro, no blue accents, no DeepSearch/Think buttons.
- Zero warnings.

---

## Checkpoint D2 — Settings screen cleanup

**Why:** The current SettingsView is functional but visually plain. The SwiftUX `SettingsFolderRow` + section layout gives clean grouped rows with consistent typography and dividers.

**What to keep from Engel:**
- Every existing setting and its behavior: the `#if DEBUG` block with "Use mock transcription" toggle and "API base URL" field (from Checkpoints 2.1/2.2), plus any export / clear-data / about rows already present.
- All `@AppStorage` bindings. Do not change how settings persist.

**What to take from the reference:**
- The `SettingsFolderRow` component with its four row types (`menu`, `external`, `selection`, `action`).
- The section + `Divider()` grouping from `SettingsListExample`.
- The `.action` row with `labelColor: .red` for destructive actions (e.g. clear data).

**Mapping Engel's settings to row types:**
- "API base URL" → `.selection` (label + current value + tap to edit), OR keep as an inline `TextField` inside the DEBUG section if editing inline is preferred. Use judgment; the `TextField` is fine if it reads cleanly.
- "Use mock transcription" → standard SwiftUI `Toggle` (not in the reference, but keep it — toggles aren't one of the four row types).
- "Clear all data" / "Reset" (if present) → `.action` with `labelColor: .red`.
- About / version / external links (if present) → `.external`.

**Typography mapping:**
- Section title "Settings" → Fraunces display (the reference uses `.system(.title2)`).
- Row labels and values → `AppTypography.mono` or Engel's existing settings font, whichever the rest of the app uses.

**Reference components (`SettingsFolderRow` + `SettingsListExample`):**

```swift
import SwiftUI

public enum SettingsRowContent {
    case menu(label: String, selectedOption: String, options: [String], action: (String) -> Void)
    case external(label: String, action: () -> Void)
    case selection(label: String, currentValue: String, action: () -> Void)
    case action(label: String, labelColor: Color = .primary, actionLabel: String? = nil, actionLabelColor: Color = .black, action: () -> Void)
}

struct SettingsFolderRow: View {
    let content: SettingsRowContent
    init(content: SettingsRowContent) { self.content = content }
    var body: some View {
        switch content {
        case .menu(let label, let selectedOption, let options, let action):
            menuRow(label: label, selectedOption: selectedOption, options: options, action: action)
        case .external(let label, let action):
            externalRow(label: label, action: action)
        case .selection(let label, let currentValue, let action):
            selectionRow(label: label, currentValue: currentValue, action: action)
        case .action(let label, let labelColor, let actionLabel, let actionLabelColor, let action):
            actionRow(label: label, labelColor: labelColor, actionLabel: actionLabel, actionLabelColor: actionLabelColor, action: action)
        }
    }

    @ViewBuilder
    private func menuRow(label: String, selectedOption: String, options: [String], action: @escaping (String) -> Void) -> some View {
        HStack {
            Text(label).font(.system(.headline, weight: .regular))
            Spacer()
            Menu {
                ForEach(options, id: \.self) { option in
                    Button(option) { action(option) }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(selectedOption).font(.system(.headline, weight: .regular)).lineLimit(1).foregroundColor(.primary)
                    Image(systemName: "chevron.up.chevron.down").font(.system(.footnote, weight: .regular)).foregroundColor(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private func externalRow(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(label).font(.system(.headline, weight: .regular))
                Spacer()
                Image(systemName: "arrow.up.right").font(.system(.footnote, weight: .regular)).foregroundColor(.secondary)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func selectionRow(label: String, currentValue: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(label).font(.system(.headline, weight: .regular))
                Spacer()
                HStack(spacing: 6) {
                    Text(currentValue).font(.system(.headline, weight: .regular)).lineLimit(1).foregroundColor(.primary)
                    Image(systemName: "chevron.right").font(.system(.footnote, weight: .regular)).foregroundColor(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func actionRow(label: String, labelColor: Color, actionLabel: String?, actionLabelColor: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(label).font(.system(.headline, weight: .medium)).foregroundColor(labelColor)
                Spacer()
                if let actionLabel {
                    Text(actionLabel).font(.system(.headline, weight: .regular)).foregroundColor(actionLabelColor)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
```

Section layout pattern (from `SettingsListExample`): a top `Text("Settings")` title, then `VStack`s of `SettingsFolderRow` separated by `Divider()`, each padded `.horizontal, 16`, with rows spaced ~20pt within a section.

**Done when:**
- Settings shows clean grouped rows with dividers.
- Title in Fraunces.
- All existing settings present and functional (mock toggle, API URL, plus whatever was there).
- Destructive actions in red.
- No SwiftUX sample data, no blue accents.
- Zero warnings.

---

## Checkpoint D3 — Globe redesign (no library component)

**Why:** This is the single biggest visual problem. The current globes are a Canvas/Metal-style 3D sphere render that looks like a Unity game asset, not an iOS app. The SwiftUX library has nothing for this — it must be written from scratch in SwiftUI.

**The replacement approach (flat, layered, native):**

Replace the 3D sphere renderer with a composed SwiftUI view: a soft radial gradient disc with an ambient outer glow. This reads as "iOS" because it uses the same material/blur language as native apps (think Activity rings, Sleep, Fitness app aesthetics) rather than literal 3D shading.

Structure (build it as a reusable `GlobeView` taking a `color` and optional `entryCount`):
- A `ZStack`.
- Bottom layer: a large soft circle filled with the globe color at low opacity (~0.15), blurred heavily (`blur(radius: 30)`) — this is the ambient aura.
- Middle layer: the main disc, a `Circle` filled with a `RadialGradient` going from a bright center (color at high luminance, offset toward top-left to suggest a single soft light source) to near-black at the edges. Center point offset, not dead center, to give it dimension without 3D math.
- Optional: 2-3 tiny faint white dots (the "stars" in the current design) scattered with low opacity — keep these subtle, they're a nice touch from the current globes.
- Subtle inner highlight: a small bright `Circle` with high blur near the light-source offset to fake the specular glow.

Constraints:
- No Metal, no SceneKit, no Canvas 3D projection. Pure SwiftUI shapes, gradients, and blur.
- Green globe and red globe use the same structure, only the hue changes. Pull the hue from Engel's existing globe color palette — do not introduce new colors.
- It must look good on the cream/white home background (cards in images) AND on the black constellation background. If one component can't serve both, make the gradient stops parameterizable.
- Keep it cheap to render — these appear on the home screen and in detail views. No per-frame animation required; a static gradient is fine. A very slow, subtle breathing animation (scale 0.98–1.0 over ~4s) is optional and only if it stays tasteful.

**Done when:**
- The home screen globes look like a native iOS visual element, not a 3D ball.
- Green and red both render correctly on white (home) and black (constellation/detail) backgrounds.
- No Metal/SceneKit/Canvas-3D code remains in the globe path.
- The old 3D globe renderer file is deleted or fully replaced.
- Zero warnings.

---

## Checkpoint D4 — Write page declutter

**Why:** The Write page has too much instructional text ("A fragment. A feeling. A half-formed thought. / No one reads this but you.", "No prescriptions. No scoring. Skip is always fine.", "Stash without sorting · skip is fine", "Tags are assigned automatically after save."). It reads as bloated. Reduce to the essential.

**Changes:**
- Keep the page title and the single-line subtitle ("Write what's true. Sort it after." is fine).
- Keep the main "What's true right now?" prompt above the text editor.
- Collapse the placeholder text inside the editor to one short line, not three.
- Keep the "Prefer your voice? Record instead" card — it's a real affordance — but it can be smaller / less prominent.
- Remove or heavily shorten the redundant philosophy lines ("No prescriptions. No scoring. Skip is always fine." and "Stash without sorting · skip is fine" say the same thing twice). Keep at most one quiet line.
- Keep "saved locally" indicator and character count.

**Constraint:** Do not remove functionality — the skip affordance and voice affordance must remain reachable. This is about reducing text weight, not removing features.

**Done when:**
- The Write page has noticeably less text.
- No duplicated "skip is fine" messaging.
- All affordances (save, skip, voice, character count) still present.
- Zero warnings.

---

## Checkpoint D5 — Constellation density and gesture fix

**Why:** With 16+ nodes the force-directed graph is an unreadable mesh of crossing lines, and the pan/drag gesture moves it in a janky way. Two separate problems: visual density and gesture feel.

**This is the hardest visual checkpoint and is partly a judgment call. Do not over-engineer it.**

Visual density options (pick the simplest that improves readability — flag which you chose):
- Cap rendered edges: only draw a link if the two nodes share 2+ tags (raise the link threshold), so the densest connections show and weak ones drop. This alone declutters significantly.
- Reduce max node count shown at once, or fade distant/weakly-connected nodes.
- Increase repulsion / spacing in the layout so nodes spread out more before settling.

Gesture feel:
- The current drag/pan "moves pretty weirdly." Investigate whether the gesture is fighting the force simulation (each drag frame perturbs the layout). If so, freeze the simulation while dragging (pause force updates on `DragGesture.onChanged`, resume on `.onEnded`), so the user pans a stable graph rather than wrestling a live physics sim.
- If there's no pan and the "weird movement" is the simulation re-settling on every interaction, damp the simulation: lower the velocity/alpha so it converges and stops, rather than perpetually jittering.

**Constraint:** Do not rebuild the constellation as a different visualization in this checkpoint. The graph concept stays. This is decluttering + gesture damping only. A full redesign (timeline, tag cloud, etc.) is a separate spec if the graph still doesn't work after this.

**Done when:**
- The graph is readable at current data volume — fewer crossing lines, clearer clusters.
- Dragging/panning feels stable, not janky — the layout doesn't fight the gesture.
- The "patterns worth noticing" cards below are unchanged.
- Zero warnings.

---

## Order of operations

1. **D1 (Ask Your Ledger)** — self-contained, low risk, immediate visible win. Start here.
2. **D2 (Settings)** — self-contained, low risk.
3. **D3 (Globes)** — highest visual impact, but custom work. Do after warming up on D1/D2.
4. **D4 (Write declutter)** — quick, low risk.
5. **D5 (Constellation)** — hardest, most judgment-heavy. Do last.

Do D1 → D2 → D3 → D4 → D5. Each lands independently; none depends on another. If any checkpoint reveals a behavioral change is needed (not just visual), stop and flag before proceeding.

## What this pass is NOT

- Not a re-architecture. No new screens, no new data, no new networking.
- Not a re-theme. Engel's fonts (Fraunces + JetBrains Mono) and color palette stay. SwiftUX sample colors (green/yellow/blue accents) must not leak in.
- Not a feature pass. The `backendID` migration, real sync, and any new functionality are out of scope and live in separate specs.

## Global done condition

- All five checkpoints complete and verified in the running app.
- Engel's typography identity intact on every touched screen (no SF Pro leakage, no blue accents).
- Zero source warnings.
- The app looks like a deliberately designed iOS app on every screen, not just the entries list and navbar.
