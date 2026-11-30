# Phase 4: problem specification

The core of v2. Spec: `build-spec.md`, feature 3 and the guardrails.

## Checkpoint 4.1: detection

Cluster `isEvidence` fragments by local embeddings when the examen opens; cache the result. Candidate at 4+ fragments over 10+ days sharing 2+ domain tags. Skip clusters whose rejection hasn't gained 3 new evidence fragments.

**Done when:** unit tests on fixture embeddings cover the thresholds, the rejection rule and the narrowing exclusion.

## Checkpoint 4.2: narrowing

Up to 3 on-device questions, one per night, each filling a slot. Answers saved with `source = .narrowing` and `hypothesisID`. Respects the cadence rule.

## Checkpoint 4.3: hypothesis

PCC drafts the statement once the slots are filled. Shown only with 3+ evidence citations, at most once a week, and as that night's one prompt. This is it / Close, let me fix it / Not this.

## Checkpoint 4.4: problem page and solved ledger

Statement in `.title2.bold()`, evidence timeline with narrowing answers marked "your answer", resolutions, domain trend, Mark solved with "What changed?". Solved ledger with time to solve.

## Checkpoint 4.5: root problems

Ask whether two named problems are the same when they share 60%+ of their evidence. Tune the threshold on your data.

## Gate

- [ ] Within 3 weeks of your own data (retro counts), at least one candidate accepted or rewritten
- [ ] All seven eval suites still pass
