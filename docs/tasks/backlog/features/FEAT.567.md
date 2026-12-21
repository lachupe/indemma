---
id: "FEAT.567"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.567 — A start record without personal data, shown and sent from the launcher
## Goal and scope

The game rewrites one small record each start (version, system and graphics lines, adapter and limits, renderer, preset,
ladder stages with times, patch-draw times, engine errors; no printed game text, no paths, no names). After an unclean start
the launcher shows it, offers Copy and Send (each Send by a click), and offers the raw log separately with a warning. The
Worker takes it at `/v1/crashes`; intake groups records by adapter, renderer and last stage. Folds FEAT.473 (the launcher
offers the log after an unclean exit) and FEAT.504's first part (crash report upload under the data consent).

Fact and owner: the start log line, `SystemReport` (FIX.996); new: `start.record`.

From the old-GPU hardening plan (docs/plan/hardening-old-gpus-draft.md, section 10, ticket T4); goal row "Old GPUs" in docs/plan/goals.md; the lowest bar is ADR 0292.

## Acceptance

- A start killed at any stage leaves a record the launcher shows on the next start.
- A test feeds a record made from a log full of names, paths and game text and finds none of them in it.
- Nothing is sent without a click; with no network Copy still works.
- Intake files one ticket for ten records of the same adapter and stage.

## Validation

The launcher's tests (stubbed start); the scrub test; a Worker test for `/v1/crashes`; quick gate.

## Decisions and evidence

- Decided (the user, 2026-12-09, ADR 0298): "Agreed, ask the user always though. If he is ok with a crash report sending. This may go around the consent for the program. Consent for the program may be used to send the report. But no private stuff! No names, any private numbers, files. What else?" The player is asked every time; nothing private is sent. The list of what a report must not hold is in ADR 0298, Consequences.
- After FEAT.565 (the ladder gives the stages).

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing; filed from the plan's draft text
Validation: none
Next action: FEAT.565
Blockers / unverified: FEAT.565

## Refresh 2026-12-22

Ready: FEAT.565 (the ladder of start stages) is done, 2d505ce0c5.
