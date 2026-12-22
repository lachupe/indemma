---
id: "FIX.267"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.267"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.267 — Bake: a lone room of water's reach ramped into the river below, the bed let down under it (7658 A Washed-out Trail class)
## Goal and scope

The user, 2026-10-24 (MAPEDIT.92, 7658 A Washed-out Trail, SHALLOW, exits east and south to the trail): "this room got cut so hard, that
player position on arrival from eastern room ends up in the river". The words: "The trail goes east and south and the northwest edge has
been completely washed down into the river far below."

**Cause, isolated** (stage snapshots of main's trial bake and a probe of `surface_bake.build()`'s sub-stages, the core's mean):
71.48 after solve, borders, rivers and drain; 71.43 before `water_bake.sheet_beds()`; 66.49 after it. The line:
`tools/water_bake.py` `sheet_beds()`, `land[cut] = f16_down(want[cut])`, the bed let down under the client's sheet; the sheet ramps there
because the grouping above it (`parent[root(u)] = root(l)` for every step not `named`) joined reach 261 (7658 alone, shallow, level
71.5) to the river reaches below it (284 and 286, drops 8.0 and 7.4, unnamed). A ramp of SLOPE 0.3 a unit down 8 units is longer than
the room is wide, so the whole room's water ramped down to the river: the client draws the same sheet (`WaterSheet.groups()`), and a
figure in water stands on it (`GroundHeight.swum_level()`, FIX.248): 64.6 at 7658's middle, 6.9 under the trail's 71.5. The planes
tiles then solved the land to that water (`planes_faces.carve_and_fill()`, the same `named` rule: 64.2 at the core after
`07-planes.tiles`). The reach's level itself (`planes_faces_stage.py` contract: `plates[rid]["water"]`) was right all along.

**One rule:** water runs from reach to reach as one sloping sheet only within one water body, the rooms of water its exits join
(either way, any way: `bake/surface_io.py` `water_bodies()`); a step between two bodies is a real fall (`water_bake.real_fall()`,
written as water.json `named`, which `sheet_beds()` and the client's `WaterSheet.is_fall()` read). 7658's exits lead only to the trail
(7657 FIELD, 7659 BRUSH): a pool of its own on the trail, the river below another body. `real_fall()` is now the one test of a real fall
for the three makers of steps (the surface's `documents()`, the planes tiles' `carve_and_fill()`, `planes_faces_stage.join_tiles()`),
which each had their own copy of the name rule.

Owned paths: `tools/water_bake.py` (`real_fall()`, water.json `bodies`), `bake/surface_io.py` (`water_bodies()`),
`bake/surface_plates.py` (rooms carry `water_body`), `tools/planes_faces.py`, `tools/planes_faces_stage.py`,
`tools/water_spikes.py` (`sheet_points()`), `bake/held_over_drops.py` (waters), `bake/verify.py`.

## Acceptance

- 7658: water at 71.5 over a bed at 70.8 on the trail's core (was 64.3 under a sheet at 64.6); its north-west edge still falls to the
  river at 63 (the words' washed-down edge), now a fall from the trail's water, not a ramp of it.
- The other rooms of water whose sheet lies under their level (rapids down one body's flume: 8197 6.71 and 8198 4.44, FIX.248's
  accepted rapid, and 36 more) are as on main: the rule changes no step within one body.
- The check (`world_bake.py --verify`, `bake/held_over_drops.py`): every room of water drawn 2 or more under its level at its middle is
  listed; it fails where that is 4 or more and the sheet of its own body alone (every step between two bodies parted) stands 2 or more
  higher: another body's water draws it down. Main's trial bake with the branch's bodies: fails on 7658 alone (6.87); the branch passes.
  The converse of the contract's `water_rooms_bed_over_their_water`: the beds lie under the sheet everywhere (at most 1.65 at a room's
  middle on both bakes), so the depth that matters is the sheet's under the level, not the bed's.

## Validation

`python3 -m unittest tests.test_held_over_drops` (bodies, `real_fall()`, the check on a made-up strip: ramped across two bodies fails,
one body's flume is listed only, the step a fall passes). Release trials main vs branch: see the handoff.

## Decisions and evidence

- Choice between "re-level the reach to its land" and "keep the room's land at its reach level": the second. The words put the trail
  above the river ("the river far below"); re-levelling 7658's water to 64 would have put the trail in the river. With the step a fall the
  land under the reach stays at its level less the shallow's depth.
- Rejected: "a step between reaches no exit joins directly is a fall" (120 unnamed falls of 1.2 or more on main, many of them one
  river's own bends: the tributaries of the Sirannon and the Bruinen); the body rule makes 12 steps falls, 6 of 1.2 or more.
- 8197/8198 River (MAPEDIT.92 asked): one body with 8196 (exits), their rapids unchanged, as FIX.248 chose (option B).
- Not done: the reach flow of pairs at one level (FIX.248's note), the planes stage's straight faces on the cell's line (the L wall at
  7658's north and west is the land's cliff side, CSFC, not changed here).

Closed 2026-10-25 by test: world_bake.py --verify held_over_drops check (no room of water drawn a storey under its level by another body, 7658 included), release bake verify ok at 7574f6012, map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-24 (Europe)
Commit: branch fix/bake-plates-reaches (the SHA is in the report to the coordinator)
Implemented: the body rule in the three step makers, water.json `bodies`, the check in --verify, the tests.
Validation: release trials `storage/tmp/bake-fixes/{main,branch}/world` (`bake/release.sh --run --no-push --snapshots --out`),
761 s and 725 s; both `--verify` pass; `bake/compare.py` differs in 12 of 24 files; the rooms and areas in
`storage/tmp/bake-fixes/differences.txt` (FIX.266: 6 plates floor -> land; FIX.267: 12 steps made falls; fine grid 658 points over 0.05,
52 over 0.5 in 6 areas: 7658 (max 7.06), 105762 The Water Eye Pond, 14974 The Festering Lake, 14640 Shadowy Lake, 12190 Marshy Ground,
the Animal Trail 110493/110494 beside the Sheepfold 110531).
Next action: the coordinator lands with a release bake; the user looks at 7658 from 7657.
Blockers / unverified: the play view at 7658 walked live; the curtains the client now draws at the 6 new falls of 1.2 or more.
Proposed TODO / changelog text: FIX.267: a room of water no exit joins to the water below it (7658 A Washed-out Trail over its river)
is no longer ramped into that water: a step between two water bodies is a fall, in the surface, the planes tiles and the join alike;
--verify fails on a room drawn a storey under its level by another body's water.
