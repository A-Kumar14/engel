# Phase 3: daily loop

The examen and the habits around it. Spec: `build-spec.md`, features 1, 4, 5 and 6.

## Checkpoint 3.1: evening examen

Sort today's unsorted fragments, control-sort the red ones, one question, one line for tomorrow, close on a count. Runs the dangling-ID cleanup and embedding catch-up on open. Records `durationSeconds`.

**Done when:** a full examen takes under 2 minutes with 5 fragments, and skip works at every step.

## Checkpoint 3.2: control sort

One tap per red fragment: in my control or not.

## Checkpoint 3.3: resolutions

The tomorrow line becomes a `Resolution`; the next examen asks kept or missed. Never written by the app.

## Checkpoint 3.4: cold-start retro

Onboarding: sort 10 things from the last month, one-tap rough date, `createdAt` backdated, `source = .retro`.

## Checkpoint 3.5: one capture surface

One interactive widget or one lock screen control that opens a single-line capture box. Siri, the Action button and Watch wait for Phase 6.

## Gate

- [ ] 7 straight days of your own use
- [ ] Examen averages under 3 minutes (from `ExamenSession.durationSeconds`)
