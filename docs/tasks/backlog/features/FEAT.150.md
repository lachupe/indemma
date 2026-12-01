---
id: "FEAT.150"
kind: "feature"
status: "open"
priority: "P2"
area: "performance/terrain"
legacy_id: "FEAT.150"
owner: "unassigned"
---

# FEAT.150 — PERF S1: LandBake re-bakes only the chunks a change touches (PERF.1 narrowed)

## Goal and scope

Type: task. Depends on: none (last of the four PERF memory items). From FEAT.136, item S1 of `indemma-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md`
(the review's PERF.1, narrowed; the shader-pass split is left out).

`LandBake` re-bakes all 108 held chunks on every discovery; S1 re-queues only the chunks a change touches
(`LandBake.changed(area)`, `WorldTerrain.land_changed(area)`, padded by `BAKE_PAD_CELLS`), one plane per level, and
no re-bake on recentre. About 7 hours plus GPU runs. Not to be confused with BAKE.10/10b (FIX.310), which is the
offline bake's speed.

## Acceptance

- After one discovery, only the chunks around it are re-queued (`stats["requeued"]`), per the spec's target shape.
- No stale texels: the spec's step 5 comparison; where texels differ, the user's look before landing.

## Validation

The spec's steps and measurement; `tools/quick_gate.sh`; GPU runs only with the coordinator's OK, no `--shot`
unless the user asks.

## Decisions and evidence

Spec: `indemma-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md` §S1.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: docs/tickets-studies-1028 (this record)
Implemented: nothing; spec written, checked against main 311c46313
Validation: none
Next action: after M1, M2 and L1: the spec's S1 steps
Blockers / unverified: coordinator's OK for GPU runs
Proposed TODO / changelog text: none
