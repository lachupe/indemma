---
id: "FIX.46"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.46"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2725-2731"
closed: "2026-11-02"
---

# FIX.46 A dark gap between A Road up a Mountain's ground and the cliff under it

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2725–2731

- **FIX.46 A dark gap between A Road up a Mountain's ground and the cliff under it** (F H · U H · I M · C S) *the user,
  live test 2026-10-03*: at A Road up a Mountain (#7637, a mild miniature at relief_scale 0.75) a dark gap stood
Fixed 2026-10-03 (CHANGELOG); the cause history is in docs/history/todo-done-2026-10.md
  **Fixed 2026-10-03** (CHANGELOG): the vertical undo landed in parallel as FIX.36 (Broken Trail, e913c65d); FIX.46
  adds FaceLip to the land-scaled nodes and tests/road_up_mountain_cliff_smoke.gd (the faces round 7637 as tall as their
  steps). Left: the ledge or stair and the walk route there still end about 2.7 short; for the planned ground and
  height unification (every ground piece built in one land-scale frame), not more per-node undoing.

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`): reviewed

What was done (2026-10-03, landed with FIX.36's vertical undo, e913c65d): the faces of a mild miniature's long-side
pieces are turned back to the land's scale up as well as east and north (`LocalSpaceRoot.unstretch_by()`), and the
lip (`FaceLip`) with them, so the cliff under 7637's edge is as tall as its step.

Checked on today's main (6a41807b8) with adra.xml: `tests/road_up_mountain_cliff_smoke.gd` green (13 checks: 7637's
west face to 7636 and south face to the river 105092 run from ground to ground, both copies alike, every mild
miniature's face as tall as its step); `tests/ground_audit_smoke.gd` green, its FIX.46 rows 0.00 in every class
(Ground, TerrainSurface, Face, Descent and Way, up and east/north; floor edges closed or met). The record's
"left" item (the ledge or stair and the walk route about 2.7 short) looks taken by the later ground unification:
the audit's "Way, up" (the way's nodes undone to the land's scale) is 0.00; the walk route itself was not measured. No code changed tonight.

Status needs-verification (it is a drawn change the user reported and has not looked at since): from above A Road
up a Mountain (7637, the Ettenmoors), its west side over End of the Cliff (7636) and its south side over the river
(105092): no dark gap between the ground's edge and the cliff under it. If it looks right, done.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
