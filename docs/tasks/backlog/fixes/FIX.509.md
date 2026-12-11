---
id: "FIX.509"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/walk-depth-rest"
---

# FIX.509 — Walked rooms still deeper than wading depth after FIX.497
## Goal and scope

No spot a figure stands on in a room it wades (SHALLOW, and the waded rooms of water) lies deeper than wading depth
(planes_faces.CHANNEL["SHALLOW"], 0.7) under the drawn water, whatever pass of the bake dug it. After FIX.497
(bake/wade.py shallows(), in the tiles) `python3 tools/walk_depth.py` still listed 21 walked rooms over 0.8.
Paths: bake/wade.py, tools/planes_join.py, tools/walk_depth.py, tests/test_walk_depth_ratchet.py.

## Acceptance

- tools/walk_depth.py on the release bake after landing: the pier 110713 Narrow Pier alone (a CITY room over the lake; the
  accepted exception), 21 -> 1.
- The pools under the falls stay outside the walk areas (only raised inside them, never lowered anywhere).

## Validation

Unit rule tests in tests/test_walk_depth_ratchet.py (walked_beds on made-up grids; walked()). Simulation of walked_beds() on the
shipped world (sheet and land of data/world at 0c8fb0caa): 1736 points raised in 635 walk areas, walk_depth 21 -> 1 (110713).
Plain quick_gate, handover_check, test_file_sizes: see Handoff. The bake must run from the planes stage (bake/stale.py:
code:planes bake/wade.py, tools/planes_join.py). No preview bake (package m1114p10 running; the whole join is the edit's scope).

## Decisions and evidence

- Cause: 18 of the 20 SHALLOW rooms are the pool under a real fall (water_verdict.sheet_beds() -> fall_beds.plunge_pools(), in
  the join after the tiles): a foot 2 points from the walked spot, pool depth 0.3 x drop up to 2.5, so the spot 2 points off the
  middle stood 0.9-1.6 under its water (14538 Rivulet near the Sirannon 1.61, 16477 The Dimrill Stair, 15045 The Dark Stream,
  119089, the Streambed of the Sirannon rooms). FIX.497's cap runs inside the tile, before the join digs.
- The other two: 101591 Drenched Lowlands (a marsh: its middle dry, a pool 2 points west 1.5 under the level, outside the cap's
  plate and disc) and 111075 Log Jam in the Anduin River (a quarter-cell room: its arrival spots read the Anduin's own reach,
  outside its plate).
- Fix at the source of the class: bake/wade.py walked_beds() is the last write to the land (planes_join, after the decks, before
  put_fine): round each walked room's middle out to its arrival spots (walker.player_spot(), PLAYER_INSET at the room's scale)
  and a point more, every wet point at most 0.7 under the drawn sheet (float16 up). PLAYER_INSET has one home (bake/wade.py).
- The tile's shallows() stays (it shapes the tile's bed that the side facts and style read); walked_beds() is the guarantee.
- Waded rooms of water (water.json `waded`, MapTerrain.waded) are included: their figures stand on the bed too; walk_depth.py
  does not measure them (terrain WATER), unchanged so as not to move the ratchet's meaning.
- tests/walk_depth_ratchet.json stays 21 until the release bake proves 1.

## Handoff / resume

Updated: 2026-11-14 CET
Commit: see branch fix/walk-depth-rest
Implemented: bake/wade.py walked()/walk_area()/walked_beds(); planes_join calls it last; tool and test updated.
Validation: unit tests pass; simulation 21 -> 1; gate results in the hand-over.
Next action: land in a package with a bake from planes; then `python3 tests/test_walk_depth_ratchet.py --lower-ratchet` (1).
Blockers / unverified: no bake run; expected count from the simulation on the shipped world.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: branch fix/walk-depth-rest implemented bake/wade.py walked_beds; ratchet stays 21 until release bake proves 1
