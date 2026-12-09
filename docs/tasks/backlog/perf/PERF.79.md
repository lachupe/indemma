---
id: "PERF.79"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.79 — A bake with unchanged inputs replays in seconds: stage 1 and stage 2 still take 15 minutes
## Goal and scope

The resume of package huntbake changed one line of `bake/tools/verify.py` and no bake input. The early steps replayed (rooms
layout 410 s to 3 s, edges 245 s to 34 s), but the land did not: stage 1 took 480 s (766 s cold), edges on the land 211 s (234 s),
stage 2 421 s (801 s). With unchanged inputs all three should read their results back in seconds.

Wanted: find which parts ran again and why (in the first run's stage 1 the story cache said "a pass forked a worker, whose code
the record does not see: nothing kept"; the stamp and the constraints had "no state kept"), and make each a kept piece with
its true inputs as the key. A verify-only or tool-only change must not move any bake step's key.

Owned paths: `bake/call_cache.py`, `bake/recipe.py`, `bake/needs.py`, the stages' keep code.

Fact and owner: none new.

## Acceptance

- Two release bakes in a row with the same inputs: the second runs no solve; every step reports what it read back.
- A change to `bake/tools/verify.py` alone re-runs the verify and nothing before it.
- The table of steps (cold, replay) is written into this ticket.

## Validation

`tests/test_bake_stale.py` and the call cache's tests; one cold and one warm release bake (COORDINATOR.md R3: lands alone); timings warn, never fail.

## Decisions and evidence

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Related: PERF.76 (the planes tiles), PERF.78 (the cave shell).

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: list what ran again in the resume and why
Blockers / unverified: none
