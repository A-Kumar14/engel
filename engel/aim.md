# aim.md

The goal of this document is to take Engel from its current half-wired state to a fully functional local-first iOS app, without inventing new features. The pitch will be made honest by either implementing what's claimed or removing what isn't there.

Backend changes are deferred. They are listed at the bottom for when the app outgrows local-only.

Each checkpoint is small enough to finish in one session. Each one has a clear done condition. Do them in order — later ones assume earlier ones landed.

---

## Decisions locked in before starting

These are assumed for the rest of the doc. If any change, the plan changes.

- Local-first. SwiftData is the source of truth. Backend is optional and used only for transcription and (eventually) insight generation.
- No new features in this pass. No chat, no real 3D constellation, no sync layer.
- Fake auth is removed entirely, not improved. Login gate is gone.
- "Two Globes" branding is purged. The product is Engel.
- Fonts are fixed via Info.plist `UIAppFonts`, not runtime registration.

---

## Phase 1 — Stop lying

The app currently has dead buttons, fake nav bars, and silent failures. Fix the surface before touching anything deeper.

### Checkpoint 1.1 — Remove the login gate

**Why:** SessionStore is theater. It accepts any 6-digit code. It blocks the user for a few seconds and pretends to send an SMS. Removing it shortens the path to the app and stops the product from lying.

**Changes:**
- `engelApp.swift`: drop the `if !session.isAuthenticated` branch. Go straight to onboarding-or-content.
- Keep `hasCompletedOnboarding` flow intact.
- Delete `LoginView.swift`, `TwoFAView.swift`, `LogoutSheet.swift`, `SessionStore.swift`.
- Remove `@EnvironmentObject SessionStore` from `AccountView` and any other view that references it.
- `AccountView` becomes about local profile state only — name, joined date, entry count. No phone number, no 2FA toggle, no sign-out.

**Done when:** App launches into onboarding (or home if onboarded), no auth screens exist, no references to `SessionStore` remain.

---

### Checkpoint 1.2 — Purge "Two Globes" branding

**Why:** The pitch and product name is Engel. Calling it Two Globes anywhere user-facing is a credibility leak.

**Changes:**
- `OnboardingView.swift`: "Two Globes" headline → "Engel".
- `SettingsView.swift`: "ENGEL · TWO GLOBES" footer → "ENGEL".
- `SettingsView.swift`: "Two Globes Export" in `exportText` → "Engel Export".
- `AccountView.swift`: same export-text fix.
- `README.md`: title and prose.
- `backend/README.md`: "Two Globes" → "Engel" (user-facing only; internal package name `two-globes-backend` in pyproject.toml can stay until we touch the backend).
- `backend/app/main.py`: FastAPI title → "Engel Backend".

**Done when:** `grep -ri "two globes"` returns only the pyproject.toml package name and backend internal comments.

---

### Checkpoint 1.3 — Fix PointerCloudView alert bug

**Why:** The `.alert` modifier is attached inside the per-bubble ForEach loop. Every bubble registers its own alert reading shared state. Tap behavior is undefined.

**Changes:**
- `ContentView.swift`, `PointerCloudView`: move the `.alert("Remove tag?", isPresented: $showDeleteAlert)` from inside `pointerBubble` to the top-level `ScrollView` modifier.
- Verify single source of truth: one `tagToDelete`, one `showDeleteAlert`, one alert.

**Done when:** Tapping any tag opens the same alert, the message correctly references the tapped tag, and deletion removes that tag from all entries.

---

### Checkpoint 1.4 — Fix GlobeDetailView's dead controls

**Why:** Three controls look tappable and do nothing: bottom nav bar, Filter button, Export button. Fragment cards also have a dead `.onTapGesture`. Each one is a small lie the user notices on first try.

**Changes:**
- Delete the entire `glassNavBar` from `GlobeDetailView`. Detail views don't need a duplicated nav.
- Delete the Filter button from `topBar`. Filtering already exists on the Entries tab.
- Wire the Export button to the same Markdown ShareLink that `SettingsView.exportText` produces, scoped to entries of this globe only.
- Make fragment cards open `EntryDetailView` via the existing sheet pattern. Pass an `onSelect: (SDEntry) -> Void` closure into the view, set `selectedEntry` in the parent.

**Done when:** No `// no-op for now` comments remain in `GlobeDetailView`. Every visible control does what it looks like it does.

---

### Checkpoint 1.5 — Fix text-path SortView's empty AI state

**Why:** Tap "Save Fragment" on a typed entry → land on SortView with `confidence: 0.0`, no suggested pointers, "low confidence" warning blaring. The warning is meaningless because no AI ran. The user thinks the AI ran and failed.

**Changes:**
- `SortView.swift`: detect text path (no AI suggestions present) and hide the confidence warning entirely.
- For text path, the header copy changes: "Sort" → "Sort" (same), but subtitle "AI suggested. You decide." → "Place it where it belongs."
- Globe selector defaults to Mixed for text path (it already does via the `.unsorted` → `.mixed` fallback, but make it explicit and not a fallback).
- Pointer section: if there are no suggestions, the section header changes from "POINTERS" to "ADD POINTERS (OPTIONAL)" and the add-pointer chip is the only thing shown.

**Done when:** Typing a fragment and saving it lands on a SortView that doesn't pretend AI ran.

---

### Checkpoint 1.6 — Fix font registration

**Why:** `Bundle.main.url(forResource:)` returns nil because the font files aren't in the bundle's Resources phase. Every `Font.custom("Fraunces", ...)` call is silently falling back to SF. The app's visual identity isn't actually shipping.

**Changes:**
- Add `UIAppFonts` array to `Info.plist` (generated from project settings — needs to be added via Xcode project's Info section, not via a plist file since this project uses generated Info.plist).
- The relevant build settings are in `engel.xcodeproj/project.pbxproj` under `INFOPLIST_KEY_*`. Need to add an entry like `INFOPLIST_KEY_UIAppFonts = "Fraunces.ttf Fraunces-Italic.ttf JetBrainsMono.ttf"` to both Debug and Release configs.
- Delete the `registerBundledFonts()` runtime registration in `engelApp.swift` — it's a worse path than `UIAppFonts`.
- **Manual step required from you:** drag `Fraunces.ttf`, `Fraunces-Italic.ttf`, `JetBrainsMono.ttf` into the Xcode project under `engel/Fonts/` and check "Copy Bundle Resources" on the engel target. I cannot do this for you safely.

**Done when:** Display text in the app actually renders in Fraunces (you'll see it instantly — the home greeting looks completely different).

---

## Phase 2 — Wire up what exists

The codebase has half-finished plumbing. This phase finishes the connections.

### Checkpoint 2.1 — Make `BackendClient.devMode` configurable

**Why:** Hardcoded to `true` means real transcription has never been exercised. Flipping it requires a recompile. Should be a settings toggle.

**Changes:**
- `BackendClient.swift`: replace `static var devMode = true` with reading `@AppStorage("backendDevMode")`. Default to `false` (use real backend).
- `SettingsView.swift`: add a debug-only section (already has `#if DEBUG` block) with a toggle: "Use mock transcription".

**Done when:** Toggling the setting changes whether the next recording hits the real Whisper endpoint, without rebuilding.

---

### Checkpoint 2.2 — Make backend base URL configurable

**Why:** `http://127.0.0.1:8000` is hardcoded. Cannot ship anywhere. Cannot point at a staging URL.

**Changes:**
- `BackendClient.swift`: read from `@AppStorage("apiBaseURL")` with default `http://127.0.0.1:8000`.
- `SettingsView.swift`: add settings row under the existing #if DEBUG block: text field for API base URL.

**Done when:** Changing the URL in settings is reflected in the next backend call without a rebuild.

---

### Checkpoint 2.3 — Make the online indicator real

**Why:** `HomeViewModel.isOnline` is never set. The green dot on the home screen is permanently gray. The app pretends to know its connection status.

**Changes:**
- `HomeViewModel.swift`: add `checkHealth()` method that hits `/api/health` and updates `isOnline`.
- `ContentView.swift`: call it in `.task` on appear, and on a 30-second timer while the home tab is visible.
- Show a single line on home: green dot + "synced just now" OR gray dot + "offline · saved locally". Already half-built in the existing home page, just needs the data.
- On error, set `isOnline = false`. Don't surface the error to the user — silent degradation.

**Done when:** Killing the backend flips the home indicator within ~30s. Starting it flips it back.

---

### Checkpoint 2.4 — Echoes: semantic search wired to iOS

**Why:** This is the easiest pitch feature to actually ship. Backend already has `/api/entries/search/semantic` and embedding generation. iOS just needs to call it and show results.

**Changes:**
- `BackendClient.swift`: add `searchSemantic(query: String, k: Int) async throws -> [SemanticSearchResult]`.
- Add `SemanticSearchResult` struct to `APIModels.swift` matching backend schema.
- `SortView.swift`: after a fragment is saved, before `onDone()`, fire the search. If results come back, show a small "Echoes" section below the save button — "You wrote this 9 days ago: [excerpt]". 2-3 results max.
- Echoes section only appears if online. Silent skip if offline.
- Tap an echo → opens `EntryDetailView` for that past entry.

**Done when:** Saving a new fragment that semantically rhymes with a past one surfaces the rhyme below the save button.

---

### Checkpoint 2.5 — Local entries reach the backend so semantic search works

**Why:** Echoes is useless if the backend's database is empty. The iOS app currently never POSTs entries to the backend. Two ways to fix: sync everything, or only sync what's needed for search.

**Decision:** Fire-and-forget POST on entry creation. No retry, no queue, no sync state. If it fails, search just won't find that entry. Acceptable for this pass.

**Changes:**
- `SortView.swift`: in `save()`, after `modelContext.insert(entry)`, fire `Task.detached { try? await client.createEntry(...) }`.
- Don't block the UI on the result.
- Use the SwiftData entry's properties to build the `EntryCreateRequest`.

**Done when:** Saving a fragment locally also creates a backend row (verifiable by hitting `/api/entries` on the backend), without blocking the UI.

---

## Phase 3 — Make insights not embarrassing

The current local insight engine fires "the green globe is louder" on 2-vs-1 splits. Cheap to fix.

### Checkpoint 3.1 — Tighten asymmetry thresholds

**Why:** `greenCount >= 2 * max(redCount, 1)` triggers far too aggressively. With one red entry and two green, you get a confident "the green globe is louder" verdict. Embarrassing.

**Changes:**
- `HomeViewModel.swift` `generateLocalInsight`:
  - Require `green + red >= 8` before asymmetry can fire.
  - Require ratio >= 2.5:1 (was 2:1).
  - If neither asymmetry nor drift nor silence nor contradiction fires, return a `question` insight instead of the current "you have N fragments across M themes" filler. Question should be honest: "Not enough signal yet to call a pattern. Keep going."

**Done when:** Loading sample data (which is 5g/5r/2m/1u) does not fire asymmetry. A fresh app with 2 green and 1 red does not fire anything.

---

### Checkpoint 3.2 — Pick one insight engine

**Why:** The backend has one engine (LLM-driven, chain-aware). The iOS app has another (heuristic, rule-based). They give different answers for the same data. Whichever fires depends on whether the backend is reachable.

**Decision (recommended):** Local engine is the source of truth for now. Backend insight generation is deferred.

**Changes:**
- `HomeViewModel.generateInsight`: stop trying the backend first. Always use local.
- Remove the `try await client.generateWeeklyInsight()` call.
- Backend's `/api/insights/weekly` route stays (it'll be useful later) but iOS doesn't call it.

**Done when:** All insights surfaced in the app come from the local heuristic. Behavior is deterministic.

---

## Phase 4 — Cleanups

Small things that don't fit elsewhere but should be fixed before this is called "done".

### Checkpoint 4.1 — Allow backdating SDEntry

**Why:** `SDEntry.init` hardcodes `self.createdAt = Date()`. Sample data has to work around this by mutating after init. Future import flows will need this.

**Changes:**
- `SDEntry.swift`: add `createdAt: Date = Date()` parameter to init.
- `SettingsView.swift` `loadSampleData`: pass `createdAt:` directly instead of mutating after.

**Done when:** Sample data loader uses init parameter, no post-init mutation.

---

### Checkpoint 4.2 — Reconcile `aiConfidence` types

**Why:** Backend says `str | None`. iOS API model says `String?`. SwiftData model says `Double?`. Any sync attempt will silently break or drop the value.

**Decision:** `Double?` everywhere. Confidence is a number. Storing it as a string was always wrong.

**Changes:**
- `APIModels.swift`: `Entry.aiConfidence: Double?`, `EntryCreateRequest.aiConfidence: Double?`.
- `engel/SDEntry.swift`: already `Double?`, no change.
- (Deferred until backend pass) `backend/app/schemas.py`, `models.py`: change type to `float | None`. Migration: SQLite will accept the column type change but existing rows with string values will be unreadable. Acceptable since dev DB is disposable.

**Done when:** No `String` representation of confidence remains in iOS. Backend change is marked TODO for the backend phase.

---

### Checkpoint 4.3 — Remove `SessionStore` references from Info dependencies

**Why:** After Checkpoint 1.1, `docs/dependencies.md` still mentions Clerk and Apple Sign In. The plan no longer needs them.

**Changes:**
- `docs/dependencies.md`: remove `AuthenticationServices` and `Clerk iOS SDK` from "Future Implementations".
- Add a line under "Removed": "Auth is local-only for now. Re-add when sync layer is built."

**Done when:** Dependency doc reflects reality.

---

# Backend changes (deferred)

Do these when the app outgrows local-only. Each one assumes a sync layer is being built around the same time.

## B1 — Reconcile `aiConfidence` to float

- `schemas.py`: `ai_confidence: float | None`
- `models.py`: `ai_confidence: Mapped[float | None]` (currently `String(16)`)
- Migration: drop existing rows or write a migration that coerces strings to floats. For now, drop is fine.

## B2 — Decide if `EntryLink` and chain-detection stays

The backend's insight engine has elaborate chain-walking logic that depends on `EntryLink` rows. The iOS app has no UI to create links. The whole subsystem is dead code in practice.

Either:
- (a) Build a UI to create links between entries, then the backend insight engine becomes useful, OR
- (b) Delete `EntryLink`, the link routes, and the chain logic in `insight_engine.py`.

Recommend (b) until there's a product reason to link entries manually.

## B3 — Auto-create embeddings on entry creation

Currently embeddings are created lazily on first search. With the iOS app firing entry creates, embeddings should be computed at creation time so the first search isn't a giant batch job.

- `routes.create_entry`: after `db.commit()`, call `get_or_create_entry_embedding(db, entry)`.
- Acceptable to make this async/background later. For now, synchronous is fine — embedding generation is fast.

## B4 — Branding cleanup

- `backend/pyproject.toml`: rename `two-globes-backend` to `engel-backend`.
- `backend/app/services/insight_engine.py`: no user-facing strings to change. Internal docstrings can stay.

## B5 — Build the sync layer (separate spec)

This is its own multi-week project, not a checkpoint. Needs:
- User identity (real auth, not the fake SessionStore)
- Sync state (server cursor, client cursor, deletion tombstones)
- Conflict resolution (last-write-wins is probably fine for this product)
- Retry queue on iOS for failed creates/updates

Don't start this until you have a real reason for the backend to exist. Right now you don't.

---

# Order of operations summary

1. Phase 1 in order (1.1 → 1.6). Don't skip ahead — 1.4 and 1.5 reference state from 1.1.
2. Phase 2.1 → 2.3 are independent. Do in any order.
3. Phase 2.4 requires 2.5. Do 2.5 first.
4. Phase 3 is independent of Phase 2 but depends on Phase 1.
5. Phase 4 anytime after Phase 1.
6. Backend phase is gated on having a real reason. Don't start it speculatively.

---

# What this list is not

- Not a feature list. The pitch's chat, real constellation, and consequence-surfacing layers aren't here. They belong in separate specs after this pass is done.
- Not a polish pass. Animations, haptics, transitions are not in scope. The goal is functional honesty, not delight.
- Not a refactor. The architecture stays as-is. No moving files around for the sake of structure.

# Done condition for the whole document

- Every checkpoint above is completed and verified by running the app.
- `grep -ri "no-op for now"` returns nothing.
- `grep -ri "two globes"` returns only pyproject.toml.
- Launching the app on a fresh simulator with no backend running shows: onboarding → home with gray offline dot → can capture, sort, save, view, edit, delete, export. No dead controls. Fonts render in Fraunces.
- Starting the backend flips the dot green. Saving a fragment shows echoes if any rhyme. Transcription works for real (not the mock string).
