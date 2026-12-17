---
id: "FIX.992"
kind: "fix"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Reproduce the recorded probe on current main and see the stated outcome"}
topic_plan: "self"
fast_check: "the recorded probe or named smoke"
deep_check: "the recorded tour or picture check"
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

Updated: 2026-12-07 Europe/Berlin
Commit: evidence only, main studied at 151fe3ff5b
Implemented: nothing; confirmed defect recorded
Validation: headless production-API probe passed; raw evidence under `<storage>/perf/render-proof-1207/`
Next action: correct complete-interval budget accounting without double-counting attribution
Blockers / unverified: corrected tour results and the remaining indivisible-work cost are not measured

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch docs/render-proof-1207 copied 2026-12-16; branch deleted. This ticket had no trace on main (the branch carried the record). Not re-verified against current main: src/runtime/world/map_window.gd still has `charge_split()` and src/runtime/core/frame_budget.gd is there, so re-run the headless production-API probe (study section 2) before changing code. The study docs are now docs/perf/rendering-proof-2026-12-07.md and docs/perf/land-shader-map-2026-12-08.md; the PERF.14/33/50 additions came with them.
