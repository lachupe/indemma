---
id: "FIX.366"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "15cf0003580f 2026-12-04"
asked_user: "2026-12-08 15cf0003580f 363effa7b26cea05 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "fixing"
stage_note: "acceptance 2026-12-08: broken, see the record"
---

# FIX.366 — Miniature rooms stand off the land: five spaces over 0.25 (small-street +0.26, chieftain's lodge, east gate of Moria, log jam, below the cliff wall)
## Goal and scope

Five miniature spaces have a room the land holds whose floor stands more than 0.25 off the land at its middle:
space:small-street (+0.26, new), space:chieftain-s-lodge (-0.81), space:the-east-gate-of-moria,
space:log-jam-in-the-anduin-river, space:below-the-cliff-wall. tests/miniature_census_smoke.gd (nightly) holds a ceiling of
4 spaces (OFF_MOST, only goes down) and is red at 5 until one is fixed. Fix each at its cause (no per-room exception,
FIX.345), then lower OFF_MOST.

## Acceptance

- tools/miniature_census.gd reports no space with worst_off over 0.25; OFF_MOST lowered to 0.

## Validation

tests/run_all.sh --no-cache miniature_census_smoke (nightly tier).

## Decisions and evidence

Found by the test audit of 2026-11-03 (pins 1): the per-room KNOWN_OFF list hid the fifth space; it became a count ceiling.

Diagnosis 2026-11-04 (probe of the census, per room; full table in the session's storage/fix366/FINDINGS.md):
- small-street +0.26 and chieftain-s-lodge -0.47 now (filed -0.81), east-gate-of-moria -0.29: a space with built plates and held
  rooms stands at one floor (terrace median / front room's floor); the held rooms follow the bake's land, flat only under the
  built plates. Fix at the land: bake/surface_plates.py miniature_terraces() (lay the terrace level under held rooms too) or
  LayoutLand.settle_on_land(); surface bake stage.
- below-the-cliff-wall (+0.73, +2.88; floor_by room, scale 0.22): stand() gives every room the front room's floor on a slope
  (LayoutPlacement.stand, "room" branch); land rooms by rule need scale 0.3 (LayoutLand.LAND_ROOM_SCALE). Surface bake stage if
  fixed on the land, none if fixed in the client.
- log-jam-in-the-anduin-river (+1.05 to +2.39): three baked land rooms carry one solved floor 5.30 while the land at their
  middles is 2.91-4.25; the land-room floor solve / flatten in the bake (heights.json "land" entries). Surface/heights stage re-bake.

## Handoff / resume

Updated: 2026-11-04
Commit: feat/borders-p1 (merge of fix/366-diagnosis; no code change for FIX.366 yet)
Implemented: nothing in code. Re-read of the baked data (data/world/surface.json terraces, heights.json) against the probe:
- A: the bake already lays the land flat at the terrace level under the held rooms too (small-street terrace 1.396, land at the held
  rooms 1.40; chieftain's lodge 33.375 / 33.38; east gate 62.156 / 62.16). So "lay the terrace level under the held rooms" is already
  true. What differs is the level the client stands the space at: floor_by none/room stands on lifted.floors (the spaces solve's
  elevation, MapLayout.realise) = 1.659 / 32.906 / 61.875, never read from the bake (GroundHeight.fine_floor is NaN for a realised
  room). settle_on_land() only exists for floor_by "cells". The two numbers are not the same number; the bake cannot match a
  client floor it is not given.
- B: same split. floor_by "room" stands every room at one number; the land under the other rooms differs (1.78 vs 4.66). Land rooms
  (each room its own floor) need scale >= 0.3 because the fine grid has 8 points a cell (0.22 leaves 1.75 points).
- C: heights.json gives 105752/105754/111075 one floor 5.3008 ("land": true); the land at their middles is 4.19/4.25/2.91 (the
  rooms are SHALLOW in a river, water.json holds them as water rooms); not traced whether the river carve lowers the land under them.
Validation: none run (no bake, no tests changed)
Next action: decide the design question (see below), then fix in one place. Question: for a small town or slope miniature (floor_by
none/room), who owns its level, the bake (terrace level, given to the client through heights.json like a land room's floor) or the
client (stand on the land under its held rooms, settle_on_land for every level kind)? In player terms: the whole street or hut
group is one flat step; should that step be where the land under it is (rooms beside the buildings never float/sink), at the cost
that the buildings' floors move 0.3-0.5 from where the spaces solve put them? For the slope (below the cliff wall) the same
choice plus: stay flat (one step, the land cut to it) or each room at its own height (needs the land to resolve a 0.22 room).
For the log jam: should the three logs stand at the river bed (2.9-4.25) or at the 5.30 the solve gave (then the bed must be
raised under them)?
Blockers / unverified: no bake run; C's carve not traced

### Slice 2026-12-03 (lane 5B, fix/lane5b-minis): the five named spaces are fixed or moved out; one more cause found and fixed (NEEDS BAKE)

Measured on main 859f3b20c with the shipped bake (tests/miniature_census_smoke.gd, log <storage>/wide-1203/l5b-measure/): 2 spaces
over 0.25: space:entering-a-damp-chamber +0.80 (new, not one of the five) and space:log-jam-in-the-anduin-river +1.56 (MAPEDIT.327).
small-street, the east gate of Moria, chieftain's lodge and below the cliff wall are no longer over 0.25 (the bake-owned level landed).
Built rooms the land stands over: 0 (was 44); rooms lifted off their ground: 41 (was 61).
Cause of the damp chamber (101674-101676, front room 101581 at 9.9055): two tests of "on its ground" on two numbers. The game's
GroundHeight.lifted_off_land() reads the room's band lift (0 here); the bake (bake/miniature_levels.py) read the answer's `offset`,
which is band lift + the relief inside the front room (0.281). Over LIFT_OFF_LAND, so the bake called the rooms lifted, kept their
plane 9.38 and wrote stand 10.19; the game held them on the land (9.38) and stood the body at 10.19.
Fix (one number, the band lift): the answer's levels carry `lift` (bake_answer.gd, schema bake_answer.json, bake/spaces.py);
miniature_levels.lift_of()/on_ground()/lifted_off() are the bake's one test and read it, used by miniature_levels(), off_storey_rows(),
fine.water_of_the_land() and spaces.drawn_floors(). Test: tests/test_miniature_levels.py
test_on_the_ground_is_read_from_the_lift_not_the_offset (+ the other synthetic tests carry `lift`).
NEEDS BAKE: found.gd bake-input (found.json `bake` gains `lift`; until then tests/found_fresh_smoke.gd is red; bake/spaces.py
reads an answer without `lift` by its offset, the old reading, so the shipped found.json keeps working until then; that fallback
in spaces_of() goes once the bake has written `lift`), then the planes stage (heights.json floors/stands). Checks that wait for it: found_fresh_smoke,
miniature_census_smoke (the damp chamber under 0.25; only the log jam, MAPEDIT.327, left), ground_height_smoke, miniature_ground_smoke.
Acceptance "OFF_MOST lowered to 0" waits for MAPEDIT.327 (log jam); OFF_MOST is a report-only number since 2026-11-15.

### Slice 2026-12-03b (lane 5B, after Fable's review)

- "On its ground" has one owner, MapLayout.on_its_ground() (facts row room.on_ground, the game's GroundHeight.lifted_off_land() on the
  band lift); the bake's miniature_levels.on_ground() is its registered mirror on the answer's `lift`. LIFT_OFF_LAND has one Python home,
  bake/grid.py, tied to ground_height.gd's by tests/test_world_bake.py test_limits_equal_the_clients.
- The bake/spaces.py read of an answer without `lift` is a `known` copy in that row, removed_by FIX.366: drop it in the landing that
  carries the regenerated found.json (its pattern `"lift" in v else` then leaves the tree and the known list).

## State 2026-11-04 (second worker; stopped before code, the job is more than one problem)

Decision (the user, 2026-11-04): one height source, the bake. The user looked at small-street and the east gate on main and says they sit
right as drawn, so the bake takes over the height the game shows today (the drawn floor must not move), lays the land at that level under
all the space's rooms, writes it, and the client reads it; the client's own computation for floor_by "none"/"room" is deleted.
Moved out of this ticket: chieftain-s-lodge (MAPEDIT.324, becomes an instance), below-the-cliff-wall (MAPEDIT.326, instance), log jam
(MAPEDIT.327, rework). Left here: small-street and the-east-gate-of-moria. OFF_MOST stays as is.

Why it stopped (found by reading, no code changed):
- The number is circular. The client's level for these spaces is `lifted.floors` = drawn.ground + entrance_lift (MapLayout.realise); drawn.ground
  = the root space's `land` + `relief` (LayoutPlacement.stand): "room" is GroundHeight.room_floor(front room), which is the bake's own floor
  of that world room (fine_floor); "cells" is the land under its cells; a nested "none" space inherits its parent's drawn ground and adds the
  spaces solve's entrance lifts (GroundHeight.entrance_lift, land.elevation). The bake's spaces answer (tools/found_gd/steps/bake_answer.gd) is made
  BEFORE the bake solves floors, so the Godot side cannot hand the bake a finished level.
- Workable shape: the answer exports each held/built room's OFFSET from its space's ground (lifted.floors - drawn.ground, i.e. the lift the
  spaces solve gave it, plus the root space's kind and front room); the bake adds its own ground (the baked front-room floor, or the land under
  the cells) in bake/surface_plates.miniature_terraces() (today the median of the built rooms' f, which gives 1.396 / 62.156 instead of
  1.659 / 61.875) and lays the land at it under all the space's rooms (the previous worker found it already is, at the terrace level). Then
  write the level per room into heights.json (like a land room's entry) and make GroundHeight.fine_floor / room_floor / ground_under /
  raise_of read it for every realised room of such a space, deleting the lifted.floors branches there (ground_height.gd ~lines 868-935) and
  the "room"/"cells" land arithmetic in LayoutPlacement.stand for them.
- Touches: bake_answer.gd, bake/spaces.py, bake/surface_io.py, bake/surface_plates.py, the heights.json writer, ground_height.gd,
  layout_placement.gd, tools/world_bake.py plumbing, plus a data bake (heights.json) before the client can stop computing: without it the
  deleted path leaves these rooms with no floor. That is a bake stage run plus client change landing together, and several GDScript tests.
- Open design point to confirm before coding: the bake level for a "room" space depends on the baked front-room floor, and that front room
  may itself sit on a terrace; the order in the surface stage (terraces are made after plates) must put the front room first.
- Rule tests wanted (synthetic, in tests/test_miniature_terraces.py style): a space's level = ground + offset for every room of every
  floor_by "none"/"room" space; held and built rooms get the same level; two spaces never share one. Ratchet: architecture_smoke height_source
  check forbids `lifted.floors` reads outside the one adapter once the client path is removed.
Next action: a fresh worker does the answer offsets + Python level + writer first (bake side, tests), then the client switch with the data bake.

## State 2026-11-04 (third worker): code complete, data bake is the next job

Done (branch feat/borders-p1; data/world not committed, rooms lack `level` until the bake):
- Answer (tools/found_gd/steps/bake_answer.gd, data/schemas/bake_answer.json): per space `floor_by` and `front_room`; top-level `levels` {room: {space, offset}}, the
  offset = band_lift(room) + the outermost space's relief (floor less that space's `land`), for every realised room, nested "none" ones under their outermost space.
- Bake: bake/miniature_levels.py (pure rule, tests/test_miniature_levels.py): "room" = the baked floor of the front room (itself a room of another space: solved
  first), "cells" / no front floor = median of (plane - offset) over the rooms on the ground; every room of the space, built and held, flat at level + offset;
  a land-room space keeps its rooms' floors and is only given its level. Hooked in tools/room_planes.py solve() after the global plane solve (the planes the
  tiles hold, so the land follows), `LEVELS` -> room_planes.write_levels() into heights.json rooms (`level`, `floor`) in tools/planes_faces_stage.py.
  bake/surface_plates.miniature_terraces() is left as the provisional surface-stage terrace (the front room is not solved there); the final level is the planes stage's.
- Client: LayoutLand.baked_floor / space_level / baked_level (layout_land.gd) are read by GroundHeight.room_floor / ground_under and LayoutPlacement.stand (land = the space's
  baked level; nested spaces add nothing). Deleted: MapLayout.lifted.floors (RoomLifts.floors), the lifted.floors branches of ground_height.gd, the "room"/"cells"
  land arithmetic in LayoutPlacement.place()/stand(), LayoutLand.settle_on_land() and its second stand pass. Ratchet: architecture_smoke height_source also counts `lifted.floors`.
- Tests run: python test_miniature_levels, test_miniature_terraces, test_bake_spaces, test_bake_speedups, test_bake_rules, test_bake_inputs_contract, test_bake_manifest,
  test_bake_stale, test_bake_planes_keep, test_folder_split; Godot: miniature_lifts_smoke (rewritten for the baked level), architecture_smoke,
  local_spaces_synthetic_smoke, layout_pipeline_smoke, elevation_frames_smoke, floors_smoke, lift_put_smoke, storeys_below_smoke. Not run (need a map, and data with `level`):
  miniature_ground_smoke, ground_height_smoke, local_spaces_smoke, found_fresh_smoke.
Next action: the full bake (found.gd bake-input to refresh found.json `bake`, then the planes stage). Then measure Small Street 2426-2428 (1.659) and the East Gate 16350 (61.875):
the level must be the front room's baked floor + offset and match what the game drew; check no land room's space lost its seat; check COVERED/LIFTED counts.
Risks: rooms with no entry in heights.json (the 2 storey-1 realised rooms) get land + lift; the front room's neighbours are solved before the space is moved, so a
step of up to the old terrace gap (0.3-0.5) may show between the space and the street; relief inside a front room is in the offset, taken at answer time.

Update 2026-11-04 (borders-p1, bake 2 item B): tools/room_planes.py solve() runs a second, warm solve after bake/miniature_levels sets the
levels, with every free room of a space on its ground pinned flat at its level (LEVEL_PIN rows), so the land outside slopes down to the
space like any join (a-space-in-fornost-1: 14.27 -> 12.45 no longer a 1.8 step). Held (built, water) and lifted rooms are unchanged.
Needs a bake to judge. Rule test: tests/test_miniature_levels.py LandSlopesDownToALevelledSpace.

Update 2026-11-04 (borders-p1, look 1): a "cells" space with land rooms on its ground takes its level from THEM (median of their floors
less offsets, bake/miniature_levels.py), so the land under every on-ground room is one height and props on the built rooms stand on it
(Hobbiton Square 1.3965 -> its land rooms' 2.25; its fountain no longer sinks 0.85). "room" spaces (Small Street, front room 1.40) are
unchanged. Needs a bake. Test: tests/test_miniature_levels.py cells_space_with_land_rooms.

Update 2026-11-04 (borders-p1, built rooms sunk by `stand`): bake 3's per-room `stand` (space level + room offset) put ten built rooms below the land that
main stood on their plane floor (101803 11.01 -> 10.50, 117345 4.14 -> 2.13, 109563 4.81 -> 2.80, 102650/1, 119049, 117590/1, 107545/6, sisters a storey).
Standing decision: floors stay as main drew them. Rule now (bake/miniature_levels.py STAND_SINK_TOL 0.05): a lifted room whose stand is below its solved
plane keeps the plane (no `stand` written; the client reads `stand` else `floor`, layout_land.gd); a stand at or above the plane (loft, perch) is kept.
Note: surface.json `stand_does_not_fit` is NOT this test: it tests the plate against the mobs' ring (a part narrower than 3.2 units: 101803 and 102650
are 3.5 wide); 117345 and 109563 are 7x7 and fit the ring, so it never listed them. It says nothing about heights. Test:
tests/test_miniature_levels.py test_a_stand_under_the_rooms_own_land_is_not_written. Needs a bake (heights stage) to show.

## Under FIX.365 (2026-12-03)

Acceptance item of FIX.365 (P0, room.floor, one owner): this is a kind of bake/verify.py guarantee_faults()'s read-back list, closed when its kind reads 0 broken on a release.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the five spaces the words name (small-street, chieftain's lodge, east gate of Moria, log jam in the Anduin, below the cliff wall); the pictures are of 101581 (the damp chamber's front room) only, whose floor meets the hill land in 101581-down/close
Missing view: each of space:small-street, space:chieftain-s-lodge, space:the-east-gate-of-moria, space:log-jam-in-the-anduin-river, space:below-the-cliff-wall: a side view at eye height along the edge of a held room, showing its floor against the land beside it

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no: the words name five spaces (small-street, chieftain's lodge, east gate of Moria, log jam in the Anduin, below the cliff wall) and no picture shows any of them; all 5 pictures are of 101581 (the damp chamber's front room, daylight). There 101581-side-east shows a flat straight-edged plate standing above the sloping land at the room's east edge (and 101581-close a square flat patch at the cliff top), but that is not one of the five named spaces
Missing view: daylight, for each of space:small-street, space:chieftain-s-lodge, space:the-east-gate-of-moria, space:log-jam-in-the-anduin-river, space:below-the-cliff-wall: a side view at eye height along the edge of a held room, showing its floor against the land beside it (and for the log jam the logs against the river bed)

## Acceptance 2026-12-08: broken

The user's words (tools/accept.py, 2026-12-08-2309.json):

> This exit north is broken. Should be an instance with icon with exit s

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (15cf000358 2026-12-04 Tickets: review round slices for FIX.703, FIX.689, FIX.366; task views); not re-verified by picture.
