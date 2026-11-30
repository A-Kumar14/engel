# Engel

Engel is an iOS digital examen. Users capture short fragments, sort them into a green globe (wins, energy, aliveness) or a red globe (frustration, heaviness, stuckness), and over time name the problems behind recurring red, work on them, and keep a ledger of the ones they've solved.

The v2 source of truth is `/docs/specs/v2/build-spec.md`. Phase checkpoints live in `/docs/specs/v2/phase-*.md`.

## Non-Negotiables
- Never prescribe, diagnose, or moralize. The app proposes a problem only as a hypothesis, phrased as a guess, citing 3+ of the user's own fragments. Only words the user accepts become a Problem.
- No clinical or identity labels. Problems describe behavior and context ("I don't start early"), never identity ("I'm a procrastinator").
- Cadence: at most one AI prompt a day, only inside the examen. A proposed hypothesis at most once a week. Sunday letter weekly. Nothing AI-generated arrives as a notification.
- No advice unless the user asks; then reflect their own solved notes first.
- Skip is always a valid option.
- Export is one tap. Delete everything is one tap and includes the CloudKit zone.
- No streaks, no scores, no guilt loops, no shame-based nudges, no praise.
- Authority stays with the human; AI suggestions are always editable. Resolutions are written only by the user.
- Crisis check is deterministic and on-device, runs before any model call, and never hides what the user wrote.

## Workflow Rules
- Read `/docs/design-system.md` before any UI work. Type is system text styles only: no custom fonts, all-caps, tracking or italic emphasis. For UI work, load the `apple-design` skill (HIG review) and `xcode-integration:swiftui-specialist` (SwiftUI code).
- Read `/docs/screens/[screen].md` before implementing that screen.
- Every new feature requires a spec in `/docs/specs/v2/` before implementation.
- Don't start a v2 phase until the previous phase's gate passes on a real device.
- Any change affecting globe visualization must reference `/docs/design-system.md`.
- AI copy follows `/docs/voice.md`.
- If you get stuck or fail twice, stop and ask instead of trying a third blind approach.
- When the user writes `/handoff`, re-write `/handoff.md` with a short summary of the important work completed in the current chat so the next chat can resume with minimal context tokens.

## Tech Stack
- SwiftUI for UI and navigation. iOS 27+ only. Swift 6 language mode, Xcode 27.
- Default actor isolation is `MainActor`; mark work that must run off the main actor explicitly.
- SwiftData: the main store syncs through CloudKit's private database; a local-only store holds embeddings and HealthKit context. Main-store rules: every property optional or defaulted, no `@Attribute(.unique)`, link by ID arrays.
- AI: on-device `SystemLanguageModel` for per-fragment work, Private Cloud Compute for cross-fragment work, both behind a `LanguageModel` protocol. No third-party AI keys in the app.
- No Engel server. The only service is `/waitlist`, and it goes away in Phase 6. `/backend` is v1 and is deleted in Phase 1.
- Prefer Apple-native frameworks before adding third-party dependencies. Use Swift Package Manager when needed.
- Pin versions deliberately and document the reason in `/docs/dependencies.md`.

## Code Layout
- `engel/App`: app entry, root `ContentView`, navigation destinations.
- `engel/Features/<Feature>`: one folder per feature (views, view models, feature logic).
- `engel/Data`: SwiftData models and persistence.
- `engel/Shared`: reusable components and utilities.
- `engel/Theme`: design tokens and typography.
- The app target uses a synchronized folder: every file under `engel/` ships in the bundle. Keep docs and notes out of it.

## Naming
- Types and views: `PascalCase`
- Properties and functions: `camelCase`
- Markdown files: `kebab-case`
- Constants: `SCREAMING_SNAKE_CASE` only when true global constants are needed

## Platform Constraint
- This project is iOS-only (plus a watchOS companion in Phase 6).
- Do not add Android, cross-platform, or `Platform.OS` style branching.

## Documentation Boundaries
- Keep specs concise and task-specific.
- Reference docs instead of duplicating them inside implementation files.
- Prefer small, scannable sections over long prose.
