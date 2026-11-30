# Phase 1: local-first core

Replace v1 storage and the backend with the v2 data model, CloudKit sync, Spotlight and on-device voice. No AI in this phase. Spec: `build-spec.md`, sections "Data model" and "Embedding rules".

## Checkpoint 1.1: spikes before any model code

- `NLContextualEmbedding` on 50 of your own fragments: mean pooling against mean plus max. Pick one by eyeballing nearest neighbours.
- A container with a CloudKit configuration plus a local configuration where the local model has `@Attribute(.unique)`. Launch on a device. If it throws, fall back to two `ModelContainer`s.
- Can the Foundation Models Spotlight tool be scoped to Engel's own index? Write down the answer; it only affects Phase 5.

**Done when:** each spike has a one-paragraph result in this file.

## Checkpoint 1.2: models

- Main store: `Fragment`, `Hypothesis`, `Problem`, `Resolution`, `ExamenSession`. Every property optional or defaulted, no unique constraints, IDs as arrays.
- Local store: `FragmentEmbedding`, `ContextSnapshot`.
- `isEvidence(_:)` in one place, with unit tests for every source, globe, control and crisis combination.
- Delete `SDEntry`, `SDInsight`, `backendID`, `aiConfidence` and the v1 insight types. Fresh store, no migration.

**Done when:** the app builds on the new models and the `isEvidence` tests pass.

## Checkpoint 1.3: CloudKit

- iCloud capability, container `iCloud.com.engel`, background remote notifications.
- Dangling-ID filter on every fetch, plus a cleanup pass function (the examen calls it in Phase 3).
- Delete everything: local stores, Spotlight index, CloudKit zone.

**Done when:** a fragment made on one device shows up on a second, and delete everything leaves both devices empty after a sync.

## Checkpoint 1.4: embeddings and Spotlight

- Embed on save into `FragmentEmbedding`. Catch-up pass: missing vectors, outdated `modelID`/`revision`, orphans.
- Index fragments in Core Spotlight on save; remove them on delete.

**Done when:** search finds a fragment by meaning, and deleting a fragment on device B removes its embedding on device A after the catch-up pass.

## Checkpoint 1.5: voice

Replace Groq Whisper with `SpeechAnalyzer`. Audio is transcribed on-device and the file is deleted.

**Done when:** voice capture works in airplane mode.

## Checkpoint 1.6: delete the backend

Delete `backend/`, `BackendClient.swift`, `APIModels.swift`, every network call and every AI key. Remove the "will sync / saved locally" health indicator.

**Done when:** `grep -ri "railway\|openrouter\|groq\|BackendClient" engel/` returns nothing.

## Gate

- [ ] A full day in airplane mode: capture, sort, voice and search all work
- [ ] Back online, the data appears on a second device
