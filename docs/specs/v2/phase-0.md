# Phase 0: ground

Get the repo, toolchain and rules ready for v2 without changing what v1 does. Spec: `build-spec.md`.

## Checkpoint 0.1: snapshot v1

**Changes:** Commit the uncommitted v1 work to `v1-final` and push. Scan for secrets first; replace the personal reply-to email with a placeholder.

**Done when:** `v1-final` is on GitHub and `git status` on it is clean.

**Status:** done (`c7b4ced`).

## Checkpoint 0.2: rewrite CLAUDE.md

**Changes:** iOS 27, Swift 6, the cadence rule, the hypothesis rules, specs in `/docs/specs/v2/`, the new code layout.

**Done when:** nothing in `CLAUDE.md` contradicts `build-spec.md`.

**Status:** done.

## Checkpoint 0.3: split the waitlist out

**Changes:** `/waitlist` is a standalone FastAPI service with only `/api/health` and `/api/waitlist/*`. Same table as v1, so it can share v1's database.

**Done when:** tests and ruff pass, the service is deployed on Railway, and a test signup from the landing page gets its confirmation email from it.

**Status:** code and tests done. Not deployed. The live landing page has no signup form (removed in `e2ca320` on `origin/main`), so decide first whether the waitlist is needed at all.

## Checkpoint 0.4: toolchain

**Changes:** `IPHONEOS_DEPLOYMENT_TARGET = 27.0`, `SWIFT_VERSION = 6.0`. Fix every concurrency error and warning.

**Done when:** a clean build has zero compiler warnings.

**Status:** done. The one concurrency warning (shared `ISO8601DateFormatter` in a `Sendable` closure) was replaced with `Date.ISO8601FormatStyle`.

## Checkpoint 0.5: feature folders

**Changes:** Split `ContentView.swift` (1,452 lines) into `App/`, `Features/<Feature>/`, `Data/`, `Shared/`, `Theme/`. Each tab is its own view; `ContentView` keeps only cross-tab state and routing. Move `aim.md` and `nextUI.md` out of the app target (they were shipping in the bundle).

**Done when:** clean build, and home, entries, write, sort, globe detail, settings and ask all behave as before.

**Status:** done and builds. Home verified on a simulator; the other tabs compile but haven't been tapped through.

## Gate

- [x] Clean build with zero warnings (simulator SDK)
- [ ] v1 runs on a real device at iOS 27 (runs on the iOS 27.2 iPhone 18 Pro simulator; a real device is still unchecked)
- [ ] Waitlist decision made; if kept, a test signup receives its email from `/waitlist`
