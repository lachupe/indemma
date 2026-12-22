---
id: "FIX.45"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.45"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2717-2724"
closed: "2026-11-02"
---

# FIX.45 Sunk in water up to the head in a creek

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2717 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2717–2724

- **FIX.45 Sunk in water up to the head in a creek** (F H · U H · I M · C S) *the user, live test 2026-10-03*: in A
Fixed 2026-10-03 (CHANGELOG); the cause history is in docs/history/todo-done-2026-10.md
  **Fixed 2026-10-03** (CHANGELOG): a lone creek run or pool (MapTerrain.pool_shape() not zero) is waded
  (walker.room_water()); the swim depths are retuned from the measured bones (tools/water_depth_probe.gd);
  tests/water_depth_smoke.gd (map tier). Left: a river course's painted banks still swim; a boat over a painted bank;
  the SWIM_EYE constant; for the single surface query of the planned ground and height unification.
  **Checked 2026-10-08:** on main (7197c614, then R.3 P1 ddc40eff: figures by the water at their feet);
  tests/water_depth_smoke.gd green on a3d74a58. Open only as the user's look at the creek.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.

## Handoff / resume

2026-12-11, fix/ground-audit-wading: ground_audit_smoke's FIX.45 check was red on main (feet +0.70 in A Gravel-bedded
Creek; 8 class f faults in lone creek, lone pool and shallows rooms). Cause: a teleport (Navigator.confirm_room with
relocate) snaps the player to Walker.player_spot() before the room's view is built, so Walker.on_drawn_ground() keeps
the spot at the room's level (the water level; the bed is carved 0.7 under it, bake/planes_faces.py WADE_DEPTH), and
nothing stood the player again once the ground was built. RoomOccupants.settle_heights(), which stands the crowd again
when the shaped rooms change, now stands the player (or its own mount) too through settle_player() on
GroundField.stand_y(). Runtime only. ground_audit_smoke green (class f 0 faults), figures_ground_smoke, crowd_smoke,
group_figures_smoke, occupant_bodies_smoke, occupant_spots_smoke green.
