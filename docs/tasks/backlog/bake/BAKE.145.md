---
id: "BAKE.145"
kind: "bake"
status: "open"
priority: "P2"
area: "fix"
renamed_from: ["FIX.1142"]
owner: "unassigned"
---

# BAKE.145 — MUME_CUTS debug switch enters the fixture key: keep it or delete it
## Goal and scope

Bake reshaping, 2026-12-14: "MUME_CUTS debug switch: still needed, or delete (it now enters the fixture key)".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- Decision recorded: keep (then it is a named bake option, not an environment variable) or delete.
- Recommended: delete. Remove the :704 early return, `CUTS_ENV` in bake_folder.gd, the three Python tests and the smoke check at :141; the key no longer varies with the environment.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

Named checks: bake_folder_smoke asserts that the fixture key does not vary with the environment (no MUME_CUTS).

## Decisions and evidence

- Python: bake/layout_py/world_surface.py:704 `load_cuts` returns early when `MUME_CUTS=off`.
- GDScript: src/shared/map/bake_folder.gd:57 `CUTS_ENV`, :126 the check; src/shared/map/world_surface.gd:619 mentions it.
- Tests: tests/test_room_facts_fixture.py:28-52 (three, incl. "preserves cuts under MUME_CUTS off"); tests/baked_fixture_smoke.gd:141 "land_key changes when MUME_CUTS toggles".
- Its only stated purpose: a before/after look at faces on one bake (docs/tasks/archive/height-field/surface-bake.md:219). An environment variable that changes what the bake reads makes the fixture key depend on the shell.

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more
