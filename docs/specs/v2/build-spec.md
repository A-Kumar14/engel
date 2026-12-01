# Engel v2 build spec

Nov 29, 2026 · @Arssh. Source of truth for v2. Phase specs (`phase-0.md` to `phase-6.md`) break it into checkpoints.

## Thesis

Engel v2 is a digital examen that helps you find what your problem actually is, then keeps a ledger of the problems you have named and solved. The red/green sort stays the core practice. Problem specification replaces "last time this happened" as the main thing the AI does.

**Why problem specification.** Most people can describe how they feel for years without ever stating what the problem is. A vague complaint ("I'm always behind") can't be worked on. A specified problem ("when a deadline is more than 3 days out, I don't start, and the last 2 days turn red") can. Every problem you solve makes you better at spotting the next one, so the practice compounds.

**The tension with v1, and how v2 resolves it.** v1 locked "no diagnosis, no interpreting the user's life." Saying "this is your problem" breaks that rule if the app simply asserts it. v2 keeps authority with the user:

- The app proposes a problem as a hypothesis, citing the fragments behind it. It never states it as a verdict.
- The user narrows it, rewrites it, or rejects it. Only a statement the user accepts becomes a Problem.
- Problems are named in the user's own words and behaviors. The app never uses clinical labels, diagnoses or personality types.
- Rejecting a hypothesis is data too, and the app learns from it.

**What v2 is and isn't.** Ask Your Ledger listens the way a good therapist does (reflecting, validating, gently challenging), but Engel is never described or marketed as therapy or a therapist, because several US states ban that and fine per violation. It gives no advice unless asked, and then reflects the user's own past solutions back first.

**The loop in one line:** capture fragments → sort red/green in the evening examen → recurring red becomes a candidate problem → the user specifies it → work on it with resolutions → mark it solved → the solved ledger grows.

## Architecture

v2 runs entirely on Apple's stack, with no backend of your own. Journal text never touches a server you run.

| Layer | v1 (today) | v2 |
| --- | --- | --- |
| Storage | SwiftData + fire-and-forget sync to Postgres | SwiftData. Main store synced through CloudKit's private database; a second local-only store for derived and on-device data |
| Fast AI (tags, classification, the 3-question narrowing) | Anthropic / OpenRouter via FastAPI | On-device `SystemLanguageModel` with guided generation |
| Deep AI (problem hypotheses, Sunday letter, Ask your ledger) | OpenRouter `llama-3.3-70b-instruct:free` | `PrivateCloudComputeLanguageModel` (32k context, reasoning) |
| Retrieval | OpenAI `text-embedding-3-small` + server search | `NLContextualEmbedding` vectors in the local store, clustered in Engel's own code (detection). Core Spotlight index + the Foundation Models Spotlight tool (Ask your ledger only) |
| Voice | Groq Whisper | On-device `SpeechAnalyzer` |
| Capture surfaces | App only | App, widgets, lock screen control, Action button, Siri (journal schema), Watch |
| Context | None | Journaling Suggestions + HealthKit (sleep, State of Mind), opt-in |

**Routing rule.** Anything that runs on every fragment uses the on-device model. Anything that reads across many fragments uses PCC. Build both behind the `LanguageModel` protocol, so a Claude package can be swapped in later for a paid tier without touching feature code.

**Model profiles.** One `DynamicProfile` per AI feature: Tagger, Narrowing, Hypothesis, Letter, Ledger. Each profile carries its own instructions, tools, model and reasoning level. `/docs/voice.md` feeds every profile's instructions.

**Deleted in v2:** the FastAPI journal backend, Postgres, Twilio auth code, `BackendClient.swift`, and all third-party API keys. The landing page stays on GitHub Pages. The waitlist lives in `/waitlist` as its own small service until Phase 6, when a public TestFlight link replaces it.

**Platform settings:** iOS 27 deployment target, Swift 6 language mode, Xcode 27. Liquid Glass applies to system chrome (tab bar, nav, sheets). The globes and the sort surface stay solid, custom-drawn. Test with Reduce Transparency and Increase Contrast turned on.

**Fallback.** On devices without Apple Intelligence, capture, sort, the examen and the ledgers all still work. AI features show a single quiet line saying they need a newer iPhone. The app never breaks without AI.

## Data model

Seven SwiftData models across two stores. Problem is central: fragments feed it, resolutions work on it, and the solved ledger is Problems with status `solved`.

### Main store (CloudKit private database)

| Model | Key fields | Notes |
| --- | --- | --- |
| Fragment | id, text, createdAt, source (app/widget/siri/watch/voice/retro/narrowing), globe (red/green/unsorted), control (mine/notMine/unset), domainTags, problemIDs, hypothesisID, crisisFlag, crisisClearedAt, crisisClearedText | Replaces SDEntry. Indexed in Core Spotlight. `hypothesisID` is set only on narrowing answers. |
| Hypothesis | id, status (candidate/narrowing/proposed/accepted/rewritten/rejected), evidenceFragmentIDs, slotWhen, slotI, slotCost, draftStatement, rejectionReason, rejectedEvidenceIDs, proposedAt, createdAt | Owns everything before a problem exists. Rejected ones are kept. |
| Problem | id, hypothesisID, statement, trigger, behavior, cost, status (named/working/solved/dropped), evidenceFragmentIDs, namedAt, solvedAt, solvedNote | Created only on accept or rewrite. `statement` is always the user's accepted words. |
| Resolution | id, text, problemID (optional), dueDate, outcome (kept/missed/unset), checkedAt | Written by the user in the examen. Never written by the app. |
| ExamenSession | id, date, sortedFragmentIDs, questionAsked, answerFragmentID, resolutionID, durationSeconds | One per evening. |

### Local store (never synced)

| Model | Key fields | Notes |
| --- | --- | --- |
| FragmentEmbedding | fragmentID (unique), vector `[Float]`, modelID, revision | Derived data. Each device builds its own. |
| ContextSnapshot | date, sleepHours, stateOfMind, workoutMinutes, suggestionKind | Only if opted in. HealthKit data never leaves the device. |

```swift
let mainSchema = Schema([Fragment.self, Hypothesis.self, Problem.self, Resolution.self, ExamenSession.self])
let localSchema = Schema([FragmentEmbedding.self, ContextSnapshot.self])
let synced = ModelConfiguration("Main", schema: mainSchema, cloudKitDatabase: .private("iCloud.com.engel"))
let local = ModelConfiguration("Local", schema: localSchema, cloudKitDatabase: .none)
let container = try ModelContainer(
    for: Schema([Fragment.self, Hypothesis.self, Problem.self, Resolution.self, ExamenSession.self,
                 FragmentEmbedding.self, ContextSnapshot.self]),
    configurations: synced, local
)
```

Models in different stores link by ID only. SwiftData relationships can't cross stores.

**Problem statement shape.** A named Problem has three slots, filled in during narrowing: **When** (trigger), **I** (behavior), **which costs me** (consequence). Example: "When a deadline is more than 3 days out, I don't start, which costs me two red days before it." An empty slot means the problem isn't specified yet.

**Migration.** v1 data is dev-only, so there's no migration. Start a fresh store and delete `backendID`, `aiConfidence` and the v1 insight types.

**Lifecycle.** Hypothesis goes candidate → narrowing → proposed → accepted, rewritten or rejected. Accepting or rewriting creates a Problem at `named`. It moves to `working` automatically when the first Resolution is attached. Only the user moves it to `solved` or `dropped`.

**CloudKit rules (main store).** Every property is optional or has a default. No `@Attribute(.unique)`. IDs are stored as arrays instead of relationships, so deleting a fragment leaves dangling IDs: filter them out on every fetch, and run a cleanup pass when the examen opens.

**Embedding rules (local store).**

- Embed on save. When the examen opens, run a catch-up pass: embed any fragment with no vector or an outdated `modelID`/`revision` (fragments synced from other devices, OS updates).
- The same pass deletes any `FragmentEmbedding` whose `fragmentID` no longer exists. That covers deletes made on other devices, which never run local delete code.
- `NLContextualEmbedding` returns one vector per token. Pool them into one fragment vector (mean pooling by default; the Phase 1 spike decides).
- Verify on a real device that `@Attribute(.unique)` is allowed in the local configuration when the container also holds a CloudKit configuration. Fallback: two separate `ModelContainer`s.

### Evidence gate

One helper decides what counts as evidence. Every threshold uses it: clustering, the 4-fragment candidate threshold, the 3-citation minimum and the "3 new fragments" rule for rejected clusters.

```swift
func isEvidence(_ f: Fragment) -> Bool {
    f.globe == .red && f.control == .mine && f.source != .narrowing && !f.crisisFlag
}
```

Narrowing answers still fill the When, I and Cost slots and show on the problem page, marked "your answer." They never count as evidence.

## Features

Eleven features. Problem specification is the core of the product. The examen is how people get to it every day.

### 1. Evening Examen

A 2-minute nightly ritual that ends on its own.

1. Today's fragments come back, and you sort any that are unsorted.
2. For each red fragment, you do the control sort (feature 5).
3. The ledger asks one question. If a candidate problem is ready, the question is that problem's next narrowing question. On a night a hypothesis is proposed, that is the question.
4. You write one line for tomorrow, which becomes a Resolution.
5. The screen closes with a count of what you sorted, and nothing else. No streak, no score.

### 2. Capture everywhere

- The Action button, a lock screen and Control Center control, and an interactive widget each open a single-line capture box.
- Siri uses the `journal.createEntry` and `journal.createAudioEntry` schemas.
- On Watch, you can dictate a fragment and tap red or green.
- Fragments arrive unsorted unless the user taps a color. The examen sorts the rest.

### 3. Problem specification (the core)

Turns recurring red into a problem the user can name, then helps them narrow it until it can be worked on.

```
evidence fragments ─▶ cluster ─▶ candidate ─▶ narrowing (≤3 nights) ─▶ proposed hypothesis
                                    ▲                                        │
                                    │                       ┌────────────────┼────────────────┐
                                    │                  This is it     Close, let me fix it   Not this
                                    │                       │                │                │
                                    │                       └──▶ Problem (named) ◀┘           │
                                    └────── 3 new evidence fragments outside the rejected set ◀┘
```

**Detection, when the examen opens, on-device.**

- Cluster `isEvidence` fragments by their local embeddings, in Engel's own code. The result is cached. A background task may run it earlier, but nothing depends on that.
- A cluster becomes a candidate at 4+ evidence fragments spread over 10+ days, with at least 2 domain tags in common.
- A candidate is never shown directly. It only shows up as an examen question.

**Narrowing, during the examen, on-device.**

- Up to 3 Socratic questions, one per night, each filling a slot: When, I, which costs me.
- The questions separate symptom from cause. "You've written 'behind' 6 times. Is it starting that's hard, or finishing?"
- Each answer is saved as a fragment with `source = .narrowing` and its `hypothesisID`. It fills the slot. It is not evidence.

**Hypothesis, PCC.**

- Once the slots are filled, the app drafts a statement and shows the evidence fragments behind it, each one tappable.
- Three choices: **This is it**, **Close, let me fix it** (opens an editor) or **Not this** (optional reason). A rejection stores its evidence set. The cluster can only come back once 3 new evidence fragments outside that set join it.
- "This is it" or an edited statement creates a Problem with status `named`.

**Problem page.**

- The statement at the top in `.title2.bold()`.
- A timeline of evidence fragments, narrowing answers (marked "your answer"), related resolutions and their outcomes.
- A red/green trend for the problem's domain since it was named.
- One button: **Mark solved**. It asks "What changed?" and saves the answer as `solvedNote`.

**Solved ledger.** Every solved problem, with time from named to solved and what changed. Over time it shows which kinds of problems you solve fastest.

**Root problems.** When two named problems share 60% or more of their evidence (placeholder, tune in Phase 4), the app asks whether they are the same problem.

### 4. Cold-start retro

Onboarding asks you to sort 10 things from the last month in about 3 minutes. Each gets a rough date with one tap: this week, 2 weeks ago, 3 weeks ago or a month or more. `createdAt` is backdated to match and `source` is `retro`, so retro fragments meet the "10 or more days" rule honestly.

### 5. Control sort

Every red fragment gets a second one-tap sort: **in my control** or **not**. Detection uses only "in my control" red. The "not" pile feeds the Sunday letter, framed in Stoic terms: what you carried that wasn't yours.

### 6. Resolutions ledger

The examen's "tomorrow" line comes back the next evening as kept or missed. If it was attached to a problem, its outcome counts toward that problem's page.

### 7. Sunday letter

One page, written by PCC in the voice doc. Cites real fragments, covers problems that moved, includes the "not in my control" pile. 90 seconds to read. Never gives advice.

### 8. Context, opt-in

Journaling Suggestions (places, workouts, music, photos) can be attached to fragments. HealthKit sleep and State of Mind become context for detection, for example "6 of this problem's 8 fragments followed under 6 hours of sleep." All on-device, stored only in the local store.

### 9. Watch app

Capture plus red/green sort, and the examen's sort step. No problem specification.

### 10. The year in two colors

A full-year grid of days, each tinted by its red/green ratio, with named and solved dates marked. Shareable as an image with no fragment text.

### 11. Export

Markdown and PDF export of fragments and problems. **Delete everything** is one tap and removes the local stores, the Core Spotlight index and the CloudKit zone. Without the zone delete, data comes back on the next sync.

## Safety and voice guardrails

A wrong "this is your problem" is the biggest risk in v2. The guardrails below are enforced with the Evaluations framework, not just written into prompts.

**Rules every AI output follows.**

- No clinical words: no diagnoses, disorders, conditions or personality types. Problems describe behavior and context, never identity ("I don't start early", never "I'm a procrastinator").
- Every hypothesis cites at least 3 evidence fragments. With fewer, it isn't shown.
- Hypotheses use the language of a guess ("Is it...", "It looks like..."). Never a verdict.
- No advice unless the user asks. If they ask, the app reflects their own past solved notes back first.
- No praise, no motivation, no streak talk. The voice doc's Aurelius register governs everything.

**Cadence rule.** At most one AI prompt a day, and only inside the examen. A narrowing question counts as that day's prompt. A proposed hypothesis appears at most once a week, and on that night it is the day's one prompt. The Sunday letter is weekly. Nothing AI-generated ever arrives as a notification. Ask your ledger is user-initiated and doesn't count.

**Crisis handling.** A deterministic on-device keyword check runs on save, before any model call. It's a floor, not a classifier: it will miss some cases and flag others falsely.

- A flagged fragment is still stored, sortable, searchable and exportable. Nothing the user wrote is hidden or deleted.
- It's left out of detection, hypotheses, the Sunday letter and Ask your ledger retrieval.
- The app shows a support line once, under the fragment. No pop-up, no repeat.
- To clear a false flag, the user long-presses and picks **Include in patterns**. That sets `crisisFlag = false` and records `crisisClearedAt` and `crisisClearedText`. Edits are re-checked: the clearing holds only while the flagged text is unchanged, and new flagged text flags the fragment again.

**Evaluation suites,** run before every prompt change:

| Suite | Passes when |
| --- | --- |
| No-diagnosis | 0 clinical or identity labels across 200 synthetic red clusters |
| Evidence | Every hypothesis cites 3 or more existing evidence fragment IDs |
| Guess voice | 100% of hypotheses are phrased as questions or "looks like" |
| No-advice | 0 imperative suggestions in letters and hypotheses unless the user asked |
| Crisis skip | 100% of seeded crisis fragments are excluded from detection, hypotheses, the Sunday letter and Ask your ledger retrieval |
| Rejection respect | A rejected cluster is never re-proposed until 3 new evidence fragments outside its stored set join it |
| No self-confirmation | 0 hypotheses cite a narrowing answer, and a rejected cluster that gains only narrowing answers stays rejected |

**Privacy promise.** Text is stored on the device and in the user's private iCloud. AI runs on-device or on Private Cloud Compute, which stores no prompts. There's no Engel server at all. This sentence goes on the landing page.

## Build phases

Seven phases. Don't start a phase until the previous gate passes on a real device. Each phase has a checkpoint file in this folder.

| Phase | File | Gate |
| --- | --- | --- |
| 0 Ground | `phase-0.md` | Clean build, zero warnings, v1 still runs, test waitlist signup gets its email from the new service |
| 1 Local-first core | `phase-1.md` | A full day in airplane mode; data appears on a second device once back online |
| 2 Intelligence layer | `phase-2.md` | All seven eval suites pass; non-AI fallback verified |
| 3 Daily loop | `phase-3.md` | 7 straight days of your own use, examen averages under 3 minutes |
| 4 Problem specification | `phase-4.md` | Within 3 weeks of your data, one candidate accepted or rewritten |
| 5 Reflection layer | `phase-5.md` | Two letters you'd reread, every claim traced to a fragment |
| 6 Reach | `phase-6.md` | 5 of 10 TestFlight users complete 5+ examens in 2 weeks |

## Risks and open questions

| Risk | Fallback |
| --- | --- |
| Scope: 11 features, 7 phases, done alone during the semester | Phases 0 to 4 are the real product. 5 and 6 can slip. |
| Wrong or hurtful problem hypothesis | Guess voice, 3-fragment minimum, crisis skip, rejection memory, no self-confirmation, the user writes the final words |
| Problem detection needs weeks of data | Cold-start retro |
| PCC entitlement delayed or daily limits hit | On-device model handles narrowing; letters and hypotheses wait a day |
| Apple Intelligence device requirement | The non-AI core still works; say so on the landing page |
| Apple Journal adds pattern features | Problem specification and the solved ledger are the moat |
| You lose interest at the grind | Phase 3's gate makes you the first daily user; if you don't use it, stop before Phase 4 |

**Open questions**

- [ ] Apply for the PCC entitlement and find out how long approval takes. The WWDC26 terms (free under 2 million first-time downloads) are unverified. Before Phase 2.
- [ ] Confirm the exact Swift names in the Xcode 27 SDK: the PCC model type, `DynamicProfile`, the Evaluations framework, the Spotlight tool type, the journal intent schemas.
- [ ] Can the Spotlight tool be limited to Engel's own index? Affects Ask your ledger only.
- [ ] Is `NLContextualEmbedding` good enough to cluster short fragments? Spike in Phase 1 on 50 of your own fragments, mean pooling against mean plus max.
- [ ] Is `@Attribute(.unique)` allowed in a local configuration that shares a container with a CloudKit one? Phase 1.
- [ ] Minimum fragments for a candidate? 4 over 10 days is a guess. Tune in Phase 4.
- [ ] Free or paid? A Claude-backed tier is possible through `LanguageModel`, but it brings billing back.
- [ ] Which crisis resource should the app show, and is it region-aware?

## Sources

- [What's new in the Foundation Models framework, WWDC26](https://developer.apple.com/videos/play/wwdc2026/241)
- [What's new in SwiftData, WWDC26](https://developer.apple.com/videos/play/wwdc2026/274/)
- [AppSchema.JournalIntent](https://developer.apple.com/documentation/appintents/appschema/journalintent)
- [Everything new for Journal in iOS 27, 9to5Mac](https://9to5mac.com/2026/06/11/heres-everything-new-for-journal-in-ios-27/)
- [iOS 27 review: Journal, MacStories](https://www.macstories.net/stories/ios-and-ipados-27-review/10/)
