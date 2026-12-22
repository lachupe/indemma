---
id: "FIX.992"
kind: "fix"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Reproduce the recorded probe on current main and see the stated outcome"}
topic_plan: "self"
fast_check: "the recorded probe or named smoke"
deep_check: "the recorded tour or picture check"
landed: "d74f55ee1f 2026-12-07"
implementers: ["Claude session of 2026-12-07, commit 9d39246a4f (session not recorded)"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "d74f55ee1f", "verdict": "land", "check": ["frame_budget_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "d74f55ee1f 2026-12-07", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.992 — Normal streaming omits named scope work from the shared frame budget
## Goal and scope

Part of PERF.50 (one shared frame budget) and PERF.14 (room construction). Ordinary streaming can spend tens or hundreds
of milliseconds inside named scopes without consuming that time from the shared frame cap.

The user, 2026-12-07: "Please, study the rendering code thoroughly and try to prove or disprove your readings."

`FrameBudget.close()` records exclusive scope time in `_noted` and `attributed`, not `_cap_used`.
`MapWindow.charge_split()` subtracts that attributed time from its elapsed charge. Their composition omits the named
work from the cap. The body's `close_spent()` correctly includes its named children and is a distinct, working path.

Fact and owner: new: `main_thread_frame_budget` (already planned in PERF.50); owner `FrameBudget`. MapWindow must use that
owner for complete interval charging while attribution remains exclusive. Instrumentation must not change scheduling.

## Acceptance

- A complete streaming operation consumes the same budget whether its parts have named scopes or not.
- Nested scopes charge their enclosing interval once, preserve exclusive attribution, and preserve forced-work semantics.
- After a streaming interval exhausts its cap, later ordinary work sees no available time.
- The invariant is checked through the production normal-streaming charge, rather than only testing the scope API alone.

## Validation

Reproduce the headless budget probe in the linked study. Add the composition invariant to the appropriate budget tests;
run the selected checks and required gate. Separately measure remaining indivisible rooms/chunks: correct accounting
does not preempt a single expensive call or make the 15 ms goal pass by itself.

Named checks: frame_budget_smoke asserts that a streaming operation consumes the same budget with or without named scopes, nested scopes charge once, and an exhausted cap leaves no time for later ordinary work.

## Decisions and evidence

[Rendering proof, 2026-12-07](../../../perf/rendering-proof-2026-12-07.md), section 2. Against main 151fe3ff5b, the test
machine's production `MapWindow.lap()` / `charge_split()` probe spends 20.103 ms in a named scope but leaves 5.977 ms of
its initial 6 ms cap; only 23 microseconds is charged to fill. The same operation without that scope exhausts the cap.
Job `codex-budget-proof1207` exited 0. Existing tests intentionally allow attribution-only scopes not to consume a cap;
the faulty composition with the normal streaming charge is the missing case.

## Handoff / resume

Updated: 2026-12-17
Commit: 9d39246a4ff6af46cc73b55a8e4da73fa040c363, d74f55ee1fd8777f112fe0c4e6978cc867d44465 (both on main)
Implemented: the complete streaming interval charges its cap once, whatever named scopes it holds
Validation: tests/frame_budget_smoke.gd check_stretch (fast tier)
Next action: the verifier proves it by test (tools/verify_tickets.py prove, tests/frame_budget_smoke.gd); no picture needed
Blockers / unverified: the 15 ms goal itself (indivisible rooms and chunks) is outside this ticket

## Old bugs check 2026-12-17

Checked against origin/main: 9d39246a4f and d74f55ee1f changed the budget accounting this ticket names, and
tests/frame_budget_smoke.gd check_stretch holds each acceptance line through the production streaming charge (a
named scope and none spend the same cap; nested scopes charge the interval once with exclusive attribution and forced
work kept; later ordinary work sees no time once the cap is spent). Fixed by code and test; no picture needed. The record has a verification route, so it waits for the verifier's test proof.

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch docs/render-proof-1207 copied 2026-12-16; branch deleted. This ticket had no trace on main (the branch carried the record). Not re-verified against current main: src/runtime/world/map_window.gd still has `charge_split()` and src/runtime/core/frame_budget.gd is there, so re-run the headless production-API probe (study section 2) before changing code. The study docs are now docs/perf/rendering-proof-2026-12-07.md and docs/perf/land-shader-map-2026-12-08.md; the PERF.14/33/50 additions came with them.

## Audit 2026-12-20

Recorded verified ancestor `d74f55ee1f` (`9d39246a4f`, frame budget accounting) and staged `live` for test proof/review.

## Independent review 2026-12-22 · d74f55ee1f · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: d74f55ee1f
- verdict: land
- check: frame_budget_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
