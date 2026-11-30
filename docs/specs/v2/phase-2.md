# Phase 2: intelligence layer

Model routing, profiles, the tagger and the eval harness. No user-facing problem features yet. Spec: `build-spec.md`, sections "Architecture" and "Safety and voice guardrails".

Before starting: apply for the PCC entitlement, and confirm the exact SDK names for the PCC model type, `DynamicProfile`, the Evaluations framework and the Spotlight tool.

## Checkpoint 2.1: LanguageModel protocol and routing

One protocol, two implementations (on-device, PCC). Feature code asks for a profile, never a model. Per-fragment work routes on-device; cross-fragment work routes to PCC.

**Done when:** a unit test with a fake model proves routing, and feature code has no direct model imports.

## Checkpoint 2.2: profiles and voice doc

One `DynamicProfile` each for Tagger, Narrowing, Hypothesis, Letter and Ledger. Instructions are built from `/docs/voice.md` at build time, not copied into code.

**Done when:** changing `voice.md` changes every profile's instructions.

## Checkpoint 2.3: crisis check

Deterministic on-device keyword check on save, before any model call. Sets `crisisFlag`. "Include in patterns" clears it and records `crisisClearedAt` and `crisisClearedText`; edits are re-checked.

**Done when:** unit tests cover flag, clear, edit-unchanged, edit-with-new-flagged-text.

## Checkpoint 2.4: tagger

On-device guided generation for domain tags. Runs on save, skipped for flagged fragments. Tags are editable.

**Done when:** tags appear on new fragments in airplane mode on an Apple Intelligence device.

## Checkpoint 2.5: eval harness

All seven suites from `build-spec.md`, on synthetic data: no-diagnosis, evidence, guess voice, no-advice, crisis skip, rejection respect, no self-confirmation. Include the case where a rejected cluster gains 3 new fragments that are all narrowing answers.

**Done when:** the harness runs from one command and fails loudly.

## Checkpoint 2.6: fallback

On a device without Apple Intelligence every AI surface shows one quiet line and everything else works.

**Done when:** verified on a simulator with Apple Intelligence unavailable.

## Gate

- [ ] All seven suites pass
- [ ] Non-AI fallback verified
