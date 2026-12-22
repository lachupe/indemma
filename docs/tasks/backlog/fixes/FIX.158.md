---
id: "FIX.158"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.158"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.158 — cliff_face_smoke red on main: the floor over a face is drawn with the plain floor shader, not its cliff variant
## Goal and scope

`tests/cliff_face_smoke.gd` (fast tier, no map) was red on main: one check failed at `check_built`
(cliff_face_smoke.gd:321 → check at :63), "and the floor over such a face is drawn with the plain floor
shader, not its cliff variant". 242 checks ran; every other check passes. Bisect for the landing that made it red
and decide whether the floor-shader choice regressed (fix the code) or the expectation was overtaken by a
deliberate change (update the check, citing the commit and decision).

## Acceptance

- cliff_face_smoke green on main, with no check weakened beyond what a cited decision supersedes.

## Validation

`tools/quick_gate.sh --no-cache cliff_face_smoke`.

## Decisions and evidence

Found while gating FIX.151 + FIX.153 (2026-10-14). Reproduced without either change, on 85cd39c59 (main
555ecf9f9 plus a test-only edit to ceilings_smoke): quick gate logs /tmp/mume3d-gate-288024 (same single
failure in the combined gate, /tmp/mume3d-gate-252092).

Bisected (session step5-fix158, worktree /home/db/mume/mume3d-bisect158 detached, one `./run.sh --headless
--script tests/cliff_face_smoke.gd` per row):

| commit | subject | result |
| --- | --- | --- |
| 78c790b27 | CHANGELOG and TODO P.16: the floor shader (ground-shader) — 6344d5bf8's parent | ok, 242 checks |
| 6344d5bf8 | Floor shader: a land variant without a river's or shallows' own water (TODO P.16, the user's yes) | FAILED, 1 of 242 |

Verdict: **expectation superseded, no code regression.** 6344d5bf8 (landed on main by merge b08d0f5b2, the
whole floor-land branch is that one commit) makes `MapTerrain.lay_floor()` draw a room of land
(terrain_type 0-3) with `terrain_land.gdshader` and keeps `terrain.gdshader` for water;
`terrain_cliff.gdshader` stays for a cliff side alone. Room 101 in the made-up map (FIELD, raised 1.5) is
land, so the check's exact file name `== "terrain.gdshader"` could no longer hold — the check now accepts the
two plain floor shaders, as `tests/variance_smoke.gd` was updated in the same commit to ("a road room may
be drawn with either"). Measured on the branch: room 101's floor is `res://src/runtime/world/shaders/
terrain_land.gdshader` (a temporary `print` in the test, taken out after the reading). The check's force is
unchanged: a floor drawn with the cliff variant (`terrain_cliff.gdshader`) still fails it, and the
neighbouring checks that keep its meaning pass (the 1.5 face is no cliff side from either room,
`GroundEdges.cliff_side` answers 0 from both). The change is the user's; 6344d5bf8 carries the approval in
its subject: "(TODO P.16, the user's yes)". Code untouched → nothing drawn differs → no rooms to look at.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin (session step5-fix158)
Next action: integrator lands `opencode/fix-158`; one file, `tests/cliff_face_smoke.gd`; indexes rebuilt by
`tools/task_index.py rebuild` in its own commit.
Blockers / unverified: none.
