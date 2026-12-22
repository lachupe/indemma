---
id: "FEAT.149"
kind: "feature"
status: "done"
priority: "P1"
area: "performance/memory"
legacy_id: "FEAT.149"
owner: "unassigned"
closed: "2026-11-09"
---

# FEAT.149 — PERF M2: the room budget never plans past its own low-water mark

## Triage 2026-10-29

Priority P2 -> P1 2026-10-29: laptop: cheap, specified, no dependency. (planner, mume3d-knowledge proposals/plan-2026-10-29/TRIAGE.md section 4; not contradicted by critic-tickets).

## Goal and scope

Type: task. Depends on: none. From FEAT.136 (review 2026-10-28, performance), item M2 of `mume3d-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md`.

`MemoryBudget.plan()` (`src/runtime/world/memory_budget.gd`) can plan the frame cache past the low-water mark that
`apply()` then reacts to by evicting every unpinned frame: on an 8 GB laptop the cache fills, evicts, refills every
few readings, and frames for the way back rebuild as stutters. One more bound: the bytes planned never exceed what is
held plus what is available above the low-water mark; a limit word `BY_LOW_WATER` names it. About 2.5 hours.

## Acceptance

- A rule test of `plan()` as a pure function: with any available/held pair, the plan never puts available under the
  mark; the limit word is reported when it is the least.
- No change on machines with room to spare.

## Validation

The memory budget smoke with the new cases; `tools/quick_gate.sh`; the spec's "How to measure".

## Decisions and evidence

Spec: `mume3d-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md` §M2.

## Handoff / resume

Updated: 2026-11-08 (Europe/Berlin; the ThinkPad confirmed)
Commit: landed as 2dc972fd7 (the room budget never plans past its own low-water mark)
Implemented: `BY_LOW_WATER` bound in `MemoryBudget.plan()` (held + available above the low-water mark, only where available is known); `words()` names it; sweep test in `tests/frame_cache_smoke.gd` (8/16/32 GB x 7 availabilities x 3 held); docs line in `docs/current/world-streaming.md`. Optional staged eviction NOT done (needs the user's yes).
Validation: `tools/quick_gate.sh frame_cache_smoke` passed; the existing checks are unchanged. No live measurement.
Next action: none; the optional staged eviction and the live perf_probe moved to FEAT.213 (parked with perf, 2026-11-08)
Blockers / unverified: none here (FEAT.213 holds the live check)
Proposed TODO / changelog text: none
