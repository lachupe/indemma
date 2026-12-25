---
id: "FEAT.118"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/height-field"
legacy_id: "FEAT.118"
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.118 — Miniatures as rooms of the bake at their own heights: open ground first, then every unstacked outdoor room

## Goal and scope

The user approved this direction on 2026-10-26 ("I guess yes"), after the miniatures study:
docs/tasks/archive/space-model/miniatures-2026-10-26.md, addenda 1 and 2. On A Steep Slope the user had asked: "We need to apply
the same terrain rules we have to the miniatures", and "not overuse the boulder wall [...] use cliff drops".

**The problem today.** The bake sees a miniature as one seat:

- `world_bake.py laid()` lays the footprint at one level.
- `surface_plates.py miniature_terraces()` lays one plate at the median of the members' floors.
- The planes stage's `FOOTPRINT_CELLS` is a soft hold.

Only the rooms at that seat are land. Every room off it (`GroundHeight.lifted_off_land()`) lays a plate drawn by the
client, with straight sides. These are the square blocks at 8175. The closed sides between the seat's rooms get the
land's closed-side barrier: the boulder walls.

**The goal.** A miniature of open ground has these properties:

- none of its rooms is built or dug (no INDOORS, CAVERN, TUNNEL or CITY terrain);
- no room stands over another in plan;
- the study counts about 20 such places once the 28 perches are left out.

Its realised rooms become room nodes of the bake's planes stage (room_planes.py, planes_faces.py), each at its own floor
and with its own sides' facts. The land's own rules then make:

- faces and cliff drops where a closed side separates two levels;
- climbs or slopes where an open way crosses between levels;
- wandering edges;
- one barrier per edge.

The client reads these rooms' floors from the bake, as it does for world rooms (`GroundHeight.fine_floor()`).

**Widened by the user, 2026-10-26:** "widen FEAT.118 to every outdoor miniature room that is not stacked, built or open, as
a second package after A Steep Slope; mark FEAT.73's seat plan superseded; add the census numbers as a nightly check."

**Packages, each in its own fresh session, each landed on its own:**

1. **P1: open ground.** This is the scope above. A Steep Slope comes first (MAPEDIT.127), then the other open-ground
   places.
2. **P2: every outdoor miniature room that does not stand over another room in plan, built or open.**
   - A built room keeps its own floor plate, walls and roof, as it has now. The bake knows that floor as a room node, and
     the land meets the plate's edge by the land's own rules (faces, skirts, wandering edges), never with a pad or a seat.
   - An open room is land at its own floor, as in P1.
   - Nothing of a miniature has one seat any more.
3. **P3: retire the seat** once P2 holds over the whole map:
   - the footprint branch of `world_bake.py laid()`;
   - the median of `surface_plates.py miniature_terraces()`;
   - the soft `FOOTPRINT_CELLS` hold;
   - `LayoutLand.settle_on_land()` and `SETTLE_GAP`;
   - `LocalSpaceRoot.seated_space()`, `seat_of()` and `SEAT_LIMIT`;
   - the scalar `level.land` readers (`footprint_level()`, `GroundEdges.room_foot_gap()`);
   - lifted plates for unstacked rooms.

   Lower `tests/architecture_allowlist.json` where the change removes violations.

**The nightly check:** `tests/miniature_census_smoke.gd`, in the nightly tier, using `tools/miniature_census.gd`. It
holds today's numbers as ceilings: the spaces whose held room is off the land, the built rooms the land covers, and the
lifted rooms. Each package lowers the ceilings it improves, as the architecture allowlist is lowered.

**Out of scope:**

- rooms stacked over another room in plan: lofts, upper storeys, perches (a tree top over its foot). These can never be
  land and stay plates, decks or models.
- miniatures nested inside instances, which stand on flat floors;
- whether a place is a miniature or an instance: the user decides per place in map review, and there is no generic rule;
- the display rule.

### P1 design (advisory read of the trial branch dffaf4529, Fable 5.1, 2026-10-26; checked against the code only where marked)

**How rooms reach the planes stage today:**
- `surface_plates.make_rooms()` builds one node per spec: rect, floor `f`, the fine stamp's sides, exits, and the
  `realised` flag. A realised room is kind "built".
- `room_planes.solve()` holds built rooms at `f`. Free rooms are solved from the prior, tilt, meets, steps, words and side
  facts.
- `side_kinds_step()` turns each shared side into a stair, slope or face (`FACE_DROP` 2.4, hills 1.5).
- A realised room's `f` is the coarse land under its rect (`fine_stage.fine_stamp()`), which `miniature_terraces()`
  replaces with the members' median. `found_tool.gd` sends the realised rects with no height.

**Prototype, behind a per-space flag** (`"land": "rooms"` on the space in `layout_hand.json`):
1. The bake input carries the flagged rooms and each room's level.
2. The bake makes them free natural nodes, not built, with equalities between members:
   `h_i - h_j = (L_i - L_j) * 4.6 * scale`. Their ways in (8186 up 8189, 8181 west 8180) place the group.
   `miniature_terraces()` skips the space, `FOOTPRINT_CELLS` drops its cells, and `massifs.py`'s square rule
   (`w < 0.75`) skips its rooms.
3. heights.json marks those rooms as land. On the client, `fine_floor()` reads the bake for them, `lifted_off_land()` and
   `land_under_lift()` are false, and `settle_on_land()` leaves the space alone.

**Constants sized for whole cells that act on rooms of 4-8 units** (scale them per space, or by the room's scale):
- `FACE_DROP`: a 2-unit drop would be a slope, not a face.
- The stair test `d/8.0`.
- `STEP_DEFAULT_NEIGHBOUR` 5/8, `WALK_CAP`, `UPDOWN_REACH`.
- The fine grid: 8 points a cell, so a 0.43 room is 3-4 points. `CORE_KEEP` 3 points, and the band inset cap is 0.
- The face geometry: `UNIT` 2, `FACE_REACH` 14, `TOP_REACH` 6, `SIDE_DEPTH`, `face_line.WANDER` 3.5, `TERRACE_WANDER` 2.4.
- `surface_recipe.py`'s mob ring and squeeze share.
- `EDGE_INSET` 3 for way ends.

Unverified: whether rects at 0.43 steps touch within `shared_side()`'s 1e-6 tolerance, and how faces behave with 3-point
cores. Expect faces to swallow rooms until the reach constants are scaled. The fine grid's resolution may be the hard limit.

## Acceptance

- Every room of an open-ground miniature is held by the land at its own floor. The client lays no lifted plate for it, and
  `land_holds()` is true for it.
- The body stands on the drawn ground: the probe's floor-minus-land at each room's middle is under 0.05.
- Between rooms of different levels:
  - a closed side is a face or cliff drop, not a client plate and not a boulder wall alone;
  - an open way is walkable: each step is within the climb rule at the miniature's scale.
- A drop between two levels is one storey at the miniature's scale, about 2 units at 0.43 (the user, 2026-10-26).
- No other place changes: the release bake's red list gains nothing new; the census
  (`tools/miniature_census_probe.gd`) is run before and after.
- Captures before and after of A Steep Slope (MAPEDIT.127) and two other open-ground miniatures (the Burned Forest,
  Intertwined Paths in the Forest).

## Validation

- The planes stage's own checks.
- A trial release bake on the desktop.
- `tests/miniature_ground_smoke.gd`, `tests/miniature_lifts_smoke.gd`, the census probe, and `tools/quick_gate.sh` with
  those smokes.
- Captures under `storage/tmp/`.

## Decisions and evidence

The user's decisions, 2026-10-26:

- **Drop height:** a storey at the miniature's scale.
- **Built places** (houses, huts, caves inside or beside their anchor room) stay as they are. The user decides per place
  in map review: "if thats a house - sometims a house fits well into the terrain. Walls, extrance with door, roof from the
  outside etc. If thats some cave, usually instance is better. But there is no generic rule." So no display rule changes
  for them.
- **Entering a built place through an outdoor model:** walk to the door, then cut.

This supersedes FEAT.73's seat plan. Its P1 "one seat" becomes per-room nodes (P1, P2 here). Its edge work (P2 there)
comes from the land's own rules at each room. Its client reading of the seat (P3 there) becomes this P3's retirement.
Two of its open decisions carry over:

- **Discovery:** an unentered miniature's rooms showing in the land as terraces or plates. Their classes and colours stay
  hidden.
- **Portal caves:** the one-cell-mouth pad rule made general.

Measurements are in the study's census. Of the 336 outdoor miniatures:

- 211 are drawn below scale 1;
- 48 of those are all open ground, and 28 of the 48 are perches.

## Handoff / resume

Updated: 2026-10-26 (bake half, branch feat118/p1-bake)
Commit: see the branch; the client half is feat118/p1-steep-slope
Implemented (bake half): `land_rooms` of the bake input (`bake/spaces.py`) -> `solved["land_rooms"]` -> surface inputs
(`surface_io.land_rooms_of()`: the group's prior = the floor its ways in give plus each room's lift) -> `make_rooms()` marks `land_room`
(kind blob, so `miniature_terraces()` skips them) -> `room_planes.solve()` ties the group by lifts (W_EQ, star on the lowest room), tilt
prior 0 and bound scaled by the miniature's scale, a way up inside the group steps by the lift, not a storey -> `planes_region.side_kinds_step()`
scales face drop, ramp and the stair half cell by the pair's scale (`land_pair_scale()`) -> `massifs.py` square rule skips them ->
`laid()`'s footprint level and `FOOTPRINT_CELLS` skip the space -> heights.json rooms carry `land: true`.
Measured (trial land bake on the desktop, A Steep Slope, 21 rooms): floors within 0.5 of the wanted levels (lifts 0 / 1.97 / 3.94 over
104.69), floor minus land at each room's middle at most 0.03, `--verify` 31 ok, 0 failed, census lifted rooms 97 -> 85 (the slope's 12
to 0), the other 472 miniatures unchanged against a control bake of the same code without `land_rooms`.
Next action: the user's walk of the faces on the slope; the planes tile's own solve (no GLOBAL_PLANES) has no land-room equalities.
Blockers / unverified: pictures not taken; `UPDOWN_PAIRS` step for touching land pairs is the lift, the massifs' up/down cut not seen on it.
Proposed TODO / changelog text: FEAT.118 P1 bake half: the rooms of a `land: rooms` miniature are rooms of the planes stage at their own levels.
Round 2 (2026-10-26, 0.375 layout, branch feat118/p1-bake): a land room's core is its whole block (no band inset), so two rooms' sides on the
shared fine-grid line meet with no free point: every closed side between levels is a face exactly on the line (profile across it: 0 0 0
then +1.7..2.1 in one point), open sides between levels stay slopes over about 3 points. The room a land room's way up leads to (Hidden
Perch 8193) takes the land's mean under its rect as its prior: floor 113.06 against land 113.06 (it was 113.4 from the 8173 + 5 order). The
cell (434,-54) keeps a peak at 115.56 (the same bake without land rooms: 117.56).

### P2 (bake half, 2026-10-27, branch feat118/p2-land-rooms)

Updated: 2026-10-27. Client half: `LayoutLand.land_rooms_by_rule()` (see the branch's earlier commits).
Input: `found bake-input --out=FILE` (found.json untouched, checked by sha) holds `land_rooms` 132 rooms over 34 spaces (the probe's client count: 129 rooms,
33 spaces; 16 built, 24 lifted).
Bake fixes (stage: the plane solve, `room_planes.solve()` and `planes_region` `held_out`):
- A built land room (plate kind "floor", or class "built" by terrain: INDOORS, CITY) was held at the group's prior `f` and its heights.json floor was never
  written by the tile (`held`), so it kept the fine stamp's stale floor (14140: 40.09 against land 44.50, 4.4 off; White Square 1.15; Bywater, Hobbiton
  Square, Road to the Hill, Ruins of a House, Trail to a Farm 0.2 to 1.2). Now a built room of a land group is a node like the open ones (tied by
  its lift, tilt held 0), solved and written with the tile.
- A land room of a whole cell alone in its group (Slopes of Caradhras, Shaded Dry Gulch, East Road) keeps its own coarse land as the prior and its
  slope prior: the neighbours' floors moved a massif's floors by up to 2.
- Not needed: constants for 2-room places with a lifted room (Dry Gulch 0 / 1.5, Narrow Goat Trail 0 / 1.25, At a Cliff ...) came out at their lifts
  (floors within 0.1 of the wanted spread), so FACE_DROP, the stair test and the rest are P1's per-scale ones.
Measured (trial against a control bake of the same code from a spaces file with `land_rooms` emptied, both stage 1 + ledges + stage 2; the control is
byte-identical to a control rerun from the planes stage on the fixed code, `compare.py`, so every difference is P2's):
- `--verify` trial 31 ok, 0 failed, exit 0 (control the same); `tools/land_rooms_probe.gd` on the trial: 129 rooms, solved floor minus land at the room's
  middle 0.027 at most for the 113 open rooms, 0.012 at most for the 16 built plates; every room is `land: true` in heights.json.
- Census (`miniature_census_probe.gd`), control against trial: lifted rooms 85 -> 61 (24 lifted rooms of the set to 0), lifted spaces 50 -> 37, covered
  spaces 40 -> 39, relief over 2: 55 -> 60, spaces off the land 4 -> 5 (the new one is `space:chieftain-s-lodge`, 2.5 cells from A Space in Dunland 1:
  its seat -0.81 where it was 0.0).
- Outside the footprints (`outside.py`: height_fine.bin, 101177 of 52.6 million points differ): rooms of the world with a floor change over 0.05: 143, every
  one within 6 cells of a land room (126 within 3, the most 6.79 on Hidden Perch 8193, a way up from A Steep Slope, as in P1), 46 over 0.25. At the
  point level, beyond 8 cells: 498 points over 0.25 in 5 bins of 20 cells, the most 0.5 except Slopes of Caradhras' massif (2.25) and one point 5.75.
  Not noise, a ripple: the group is placed by its ways in, its neighbours follow (Narrow Goat Trail 7.27 -> 10.43 and its chain north 112729-112736 down
  1.5 to 2.4).
- New verify note: `floor plate 14140 at 46.23 over the land beside it (west 11.71)` (A Space in Dunland 2, a house on a drop; the control's was 44.5, no note).
Captures (off-screen, angled, before = control, after = trial): storage/tmp/f118p2/pics/{control_world,trial_world}/ (old-outpost, trail-to-a-farm,
white-square, dry-gulch, dunland-2).
Next action: the user's walk of the lifted rooms of the 2-room places and Dunland 2's house on its drop; P3 (retire the seat) once it holds.
Blockers / unverified: the 3 whole-cell spaces are no-ops of the rule (a client choice: raise LAND_ROOM_SCALE to 1.0 to leave them out); the lifted
2-room places' faces were not walked.
Proposed TODO / changelog text: FEAT.118 P2 bake half: a built room of a miniature's land rooms is solved with its group (flat, written with the tile); 32
miniatures (129 rooms) are land of the bake at their own floors.

### P2 follow-up: a climb between levels is a cliff (2026-10-28, branch fix/climb-lifts)

The user, 2026-10-28, at Dry Gulch: "Work on a fix here and then land it". On release bake 2026-10-28a, 113193 (the ledge, "a rocky ledge higher on
the gulch's steep side", CLIMB up from 113182) stood 1.5 over the gulch, its lift: a storey at half scale. On the 2-unit fine grid that is a 35°
grass bank under a man's height, so the climb had no wall to climb. The ledge's other closed sides fell back to the hills' border accents (a
dry-stone wall on a third of edges, cairns), so it read as a walled pen, and the way-up stair lay flat on the grass.
Fix (bake input, `surface_io.climb_lifts()`, before the prior): a CLIMB up between two open land rooms of one miniature that touch stands the upper
room over the lower by the world's neighbour step (`planes_faces.step_of(neighbour=True)`: 6 a ledge or rocks, 8 a cliff; the user, 2026-10-21:
"a much more radical drop. To justify the up / down exits"), if the words name a step in the land. The rooms over it rise with it. A built floor
keeps its lift, and so does a climb whose words name no land: 17175 Lookout, a tree's crown over 16739, got the default 5 and stood on a mound.
Moves 6 rooms: 113193 Dry Gulch, 97983 At a Cliff, 17263 Before the Top of the Hill, 12535 Foot of the Hill, 114558 Narrow Goat Trail,
22650 The Valley Edge, each to 8 over its lower room. Trial (storage/tmp/f118p2/climb, the P2 code plus this): `--verify` exit 0. Each place is now
a face with its climb drawn on it, with no stone pen, boulder ring or flat stair (storage/tmp/dg/cmp-{trial,climb}/).
Unverified: the ledges are flat-topped blocks with straight faces on their rect's lines (the land room's block); walk them.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
