---
id: "FIX.319"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.319"
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.319 — barrier_preload_smoke red under load (made 32-34, wants >40)
## Goal and scope

barrier_preload_smoke fails now and then under load: "made 32" / "made 34" against more than 40 expected, the test starting
26 s late (perf/cold-readbacks gate, perf/runtime-keep gate, FEAT.137's gate, 2026-10-29). Green alone every time.
Find what the count depends on (frames or wall time while the machine is busy) and make the check measure the rule, not
the machine's speed.

Owned path: `tests/barrier_preload_smoke.gd`. The preload (`src/runtime/world/barrier_preload.gd`) is unchanged.

## Acceptance

- The check holds in any order a shared Godot runs it: the preload makes exactly the meshes not made yet
  (made == cached after - cached before), each is taken (adopted == made), and all are made in the end (> 40).
- Green alone and after `floors_smoke` in one shared Godot.

## Validation

- Reproduced on the desktop with the failing gate's shared order (`tests/shared_runner.gd` with architecture_smoke,
  terrain_facts_smoke, floors_smoke, barrier_preload_smoke): main's check fails ("made": 32), the new one passes
  ("cached before 54, after 86"). Alone: made 86, before 0, green.
- `tools/quick_gate.sh barrier_preload_smoke` on the desktop (see the handoff).

## Decisions and evidence

- Not the machine's speed: the count depends on the order. `floors_smoke` leaves 54 of the 86 barrier meshes in
  NatureKit's/GrowthStems' caches (the shared runner's reset_statics() does not clear them), so the preload after it
  makes only the 32 missing. A busy machine packs the shared lists differently (run_all.sh: longest first by the
  last times), which put the test after floors_smoke (gate mume3d-gate-1962264, shared-5).
- The check was changed, not the reset: the preload's own rule (make what is missing, keep what a room made) is
  what the test is for.

## Handoff / resume

Updated: 2026-10-29 (laptop agent)
Commit: see branch fix/barrier-preload-load
Implemented: the test counts the cached meshes before and after and checks the rule instead of "made > 40".
Validation: above.
Next action: land.
Blockers / unverified: whether other tests share floors_smoke's leftover caches and assume them empty was not checked.
Proposed TODO / changelog text: "FIX.319: barrier_preload_smoke checks the preload's rule (makes what is missing), so
a shared run after floors_smoke no longer fails it."

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
