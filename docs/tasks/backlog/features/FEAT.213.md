---
id: "FEAT.213"
kind: "feature"
status: "parked"
priority: "P2"
area: "performance/memory"
renamed_from: []
owner: "unassigned"
---

# FEAT.213 — PERF M2 follow-up: staged eviction in MemoryBudget.apply() and the live perf_probe before/after (from FEAT.149)
## Goal and scope

FEAT.149's two leftovers, split out so FEAT.149 can close (it landed as 2dc972fd7):

- Optional staged eviction in `MemoryBudget.apply()` (`src/runtime/world/memory_budget.gd`): evict down to the mark in steps
  instead of every unpinned frame at once. Needs the user's yes.
- The live `perf_probe` before/after of `indemma-knowledge/proposals/review-2026-10-28/specs/PERF-memory.md` §M2 "How to measure".

## Acceptance

- The user has said yes or no to staged eviction; if yes, a rule test of `apply()` that never evicts below the mark in one step.
- The perf_probe numbers before/after are recorded here.

## Validation

`tools/quick_gate.sh frame_cache_smoke`; the spec's live perf_probe.

## Decisions and evidence

Parked 2026-11-08 with the perf track (the user's focus: sides, openings, secrets first).

## Handoff / resume

Updated: 2026-11-08 CET
Commit: none
Implemented: nothing
Validation: none
Next action: ask the user about staged eviction when the perf track resumes
Blockers / unverified: the user's decision
