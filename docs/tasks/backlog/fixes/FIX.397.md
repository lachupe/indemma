---
id: "FIX.397"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.397 — Instance rooms: the land bake lays their sides in the world; tree rooms in instances lost their leaves
## Goal and scope

FEAT.67 P2.2 (S3.4 step 0 and S3.1's gap). Two live bugs on main, both for rooms inside instances (local spaces: place_of() "local").

1. The land bake laid side pieces for rooms of local spaces at their old MMapper cells in the world: bake/world_bake.py passed the solve's
   `height` (a floor for every room of a space too) to coarse_bodies.extras() and side_compose.extras(), so those rooms counted as land
   rooms (~871 edges with pieces, census "bake local 1081"; 559 more in the header's `land`). The client then stood its fence, hedge and
   rock builders down there (drawn_by_bake), so ~700 sides inside instances had none (1589 Paddock, elven village), while their thickets
   stood in the open world. Fix: `bake/spaces.py land_floors()` gives the side passes only the rooms on the land (a room of a space only
   where the client realised it in the world's frame: a small room); an edge with a face off the land is `local_space`, no pieces, no
   coarse mark, so not bake-listed. Client guard: SidePieces.of() excludes a closed side with a local room (off_land()), unless the
   header lists it for a city (its own drawer, S3.2): a file made before the fix has those pieces. Caves keep their kit walls.
2. S3.1 deleted RoomTrees.build_canopy_boundary; the bake lays the canopy only on the land, so rooms up a tree inside instances (~164
   sides) and small rooms (~19) had no leaves. Restored from b61b83b90^ (with WALLED_GAP, walled_across), called from RoomSides.build_side()
   only where SidePieces.drawer_of() says `aloft`, never `bake`: one drawer per side. Allowed under runtime_edge_deciders (room_sides.gd 3)
   with a reason, until S3.4 B frames the instances.

## Acceptance

- No edge with a face off the world's land has pieces or is listed as bake-drawn (tests.test_side_compose InstanceRooms).
- A tree room inside an instance has its leaves and limb from the client (terrain_smoke: leaves only where drawer_of() is not `bake`).
- side_one_drawer_smoke: no new double.

## Validation

Python: test_side_compose test_side_pieces test_file_sizes test_tiers_declared test_bake_spaces. Smokes: side_draw, architecture,
scripts_compile, terrain (with --map), buildings, side_one_drawer. Captures in storage/p22-fix-instances/{before,after}: 1589 (eyes, orbit),
17163 Upon the Silver Boughs (space:upon-the-silver-boughs), 11322 Tree Platform (space:rope-bridge). Before: no hedge or fence inside the
Paddock, no leaf wall round 17163's deck. After: hedge and fence round the Paddock, leaf wall round 17163. The bake half (no pieces at
the old cells in the open world) shows only after the landing's bake.

## Decisions and evidence

- The cause of bug 1 is the floors given to the side passes (world_bake), not side_compose's local_space reason, which works once a face is
  not in the world's rooms. side_pieces.py (at its cap) is untouched; side_pieces.bin already takes heights.json (land only).
- Landing bake 1 (2026-11-08) failed its verify on pits: 9 unsaid ringed stands (3485, 113545, 112870 ...). Cause: coarse_bodies used the floors
  for two things, which rooms carry marks and which rooms the land's ridges keep clear of (`avoid` rects, `caps`: a crest at most RAISE over a
  room's floor). With the instance rooms gone from its world, 593 of 650 kept ridge records lost avoid/caps near the old instance cells
  (113545: 151 -> 139 caps; 3485: 100 -> 96) and 322 ridges changed chain, so escarpments rose round rooms beside them. Fix: coarse_bodies
  plans on every floor as before (the land as main had it) and drops the marks of edges with a face off the land (`on_land`,
  unmark_off_land()); side_compose keeps land_floors(). The ridges at the old instance cells stay land as on main (S3.4 B frames them).
- After the bake: census `bake` local ~1081 -> 0, no_record local +~1081 (the share of client-drawn sides rises ~0.028 until S3.4 B).

## Handoff / resume

Accepted 2026-11-09: the user, in-game: "it's a miniature, but all looks good".

Landed on main 4d3da38ea (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08
Commit: see the branch fix/67-instance-sides
Implemented: both fixes above, rule tests, smoke update.
Validation: as above; quick_gate in the report.
Next action: land with a bake (side_pieces.bin, sides.json, edges.json.gz regenerate); then S3.4.
Blockers / unverified: the bake half before the landing's bake.
