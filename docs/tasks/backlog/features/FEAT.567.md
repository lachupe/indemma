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

- Open with the user (plan section 9, decision 3): what a crash report may send, and when (proposed: the start record only, each time asked).
- After FEAT.565 (the ladder gives the stages).

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing; filed from the plan's draft text
Validation: none
Next action: the user's decision 3, then FEAT.565
Blockers / unverified: decision 3; FEAT.565
