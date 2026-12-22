---
id: "FIX.121"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "FIX.121"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "804-879"
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.121 Tall falls outdoors: a flat-topped table with sheer straight faces

## Current triage

Tall-falls trial is present in main behind INDEMMA_TALL_FALLS=1; old Not landed note is stale. Off by default, and documented real cliff-mesh failures/footprint and joined-slope cases remain. Reconcile before using trial for presentation, do not silently enable it.

Evidence: ["TODO.md:804", "src/map/terrain_facts.gd:1017", "git 5acf1e7a /af40641f ancestors of origin/main"]

## Triage 2026-10-29

Item (5) also holds 15279's east side (Mountain, the dark straight line in mapedit11-15279-looking-east-after.png), moved here from FIX.115 when that closed as covered by FIX.268. Triage 2026-10-29 (critic-tickets D2-27).

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 804–879

- **FIX.121 Tall falls outdoors: a flat-topped table with sheer straight faces** *the user, of the Grey Mountains
  climb: "This is a very strange abrupt block on the eastern side"; FIX.36 at Broken Trail (8444); the Worn Trail
  tower's straight foot; his rule: nothing natural follows a cell line, the land itself is the cliff.* A trial is on
  the branch `tall-falls`, **off unless the game is run with `INDEMMA_TALL_FALLS=1`**, for the user to judge from the
  pictures (captures-2026-10-08/tall-falls/, INDEX.md). Not landed.
  *Who draws a fall today.* The baked land draws the free cells (its scarp rule stands a level up to a midline
  and drops it). The client draws every side of a room: towards another room the ground runs on as one slope
  (`joined`), or a face stands on the cell's line; a face over 2.56 that no way climbs is a cliff side
  (GroundEdges.cliff_side()): the upper floor is cut back along a line that wanders 4.5, a faceted cliff mesh stands
  from a toe at most 5 out, and the two floors lean by their shoulders (TerrainFacts.shoulders(): the upper sags 0.12
  of the fall, 4 at the most, the lower rises 0.15, 5 at the most), only where the room may shoulder (dry land, one
  whole cell, no way up or down, not raised). Towards open land a room eases down to it (MERGED) or keeps its level
  with a face on its edge (FACED: the land more than 10 off). Beside a footprint nothing of the room moves.
  *Counted on adra.xml, the outdoor sides of the world's rooms by what draws them (all, over 2.56, over 4.6, over
  9.2, over 18.4):* two rooms joined as a slope 30,970 / 2,566 / 835 / 81 / 6; two rooms, neither joined nor a face
  nor a way (not looked into) 4,790 / 991 / 427 / 59 / 0; a ledge or a way up or down on the side 526 / 205 / 66 /
  24 / 0; a cliff side where both grounds may move 101 / 101 / 101 / 101 / 30, where one may 212 / 212 / 133 / 94 /
  40, where neither may (a table both ways) 42 / 42 / 25 / 16 / 7; another face (a held wall, a plinth, water
  above) 150 / 11 / 8 / 3 / 1; a room beside open land with a face on its edge 396 / 115 / 110 / 31 / 1 (half the
  cells' difference), easing down 6,078 / 306 / 22 / 3 / 0; a room beside a footprint 448 / 113 / 68 / 26 / 11.
  *The trial* (TerrainFacts.tall_falls(), TALL_FALL, TALL_SAG, TALL_RISE, TALL_BREAK): on a cliff side over a
  storey (4.6) the same shoulders go deeper, 0.42 of the fall each, 10 at the most, so a fall of 20 is two slopes of
  8.4 and a crag of 3.2; each lattice point along the side keeps between half and all of that, so crest and toe run
  in bays 4 across; each room keeps its level middle (radius 3) and a way's bed is left alone. Everything that
  stands on the ground and the cliff's mesh read the same height, so they follow. It decides nothing new: the same
  259 sides over a storey take it, in the rooms that may shoulder.
  *What the pictures show.* At Broken Trail and in the Redhorn Pass the ground itself climbs the first third of a
  tall face and the crag above is shorter; from the play camera's distance the change is slight. **The Grey
  Mountains climb and the Worn Trail tower do not change at all:** the climb's rooms have ways up and down, so they
  may not shoulder, their fall is to water rooms, and 7646's 22.6 to the rapids is drawn as a joined slope; the
  tower is a footprint.
  *Cost:* no more draw calls or primitives (Broken Trail 1,365 and 488,713 off, 1,354 and 479,700 on; Redhorn 2,764
  and 965,198 off, 2,767 and 971,129 on); frame times within their noise (31.7 and 37.0 ms, 79.0 and 70.0). A room's
  build time was not measured apart: the height comes from the same array.
  *Tests with the trial on:* figures_ground_smoke, ledge_smoke, ground_audit_smoke and world_surface_smoke pass.
  ground_edges_smoke and cliff_face_smoke fail, on the bounds they hold for the shoulders as shipped (4 and 5) and on
  four things that are real with it on: two floors along one side part by 0.02 (9813, 9814); the cliff's mesh has a
  fan triangle, 3.0 of steep sheet edge unmet, and a step of 2.55 in its crest at a joint.
  *What a real answer still needs, in the order of what it would reach:* (1) the rooms that may not shoulder
  because a way goes up or down from them (the climb): let the ground lean and keep the stairwell's corner level;
  (2) a fall to a water room: the upper ground may lean, the slope ending at the bank; (3) a room beside open land
  more than 10 off (110 sides over a storey): ease to the land with a short crag in place of the face on its edge,
  which needs the land's own line there; (4) a room beside a footprint (68): the footprint's ground and the room's
  meeting on a slope, which would also carry the Worn Trail tower in place of its rock foot; (5) the 427 sides that
  are neither joined nor a face; (6) a reach wider than the shoulder's 6 units, so that a fall of 20 is not two
  slopes of 55 degrees; (7) the free cells are the bake's.

  **Round 2 (2026-10-09 morning; pictures: captures-2026-10-08/tall-falls/round2/).** Done, behind the switch: (1) a
  room with a way up or down may lean, the corner its way stands in by default (up north-east, down north-west) kept
  level from both rooms that share it; (2) a fall to a water room needed nothing more: the upper ground leans to the
  cell's line and the water keeps its own; (5) the shoulders reach the whole half cell (TALL_REACH 8, carried in the
  edge's array; 6 as shipped); (6) of the four faults one is mended: floors along a side no longer part (9813 and
  9814; the first cut of this round parted floors by up to 9.9 where one room had a way's corner and the next had
  not, found by ground_edges_smoke and mended).
  **Not done:** (3) the joined slopes over a storey (835; 7646's 22.6 to the rapids): nothing built; (4) rooms beside
  a footprint (68): nothing built, the Worn Trail tower keeps its foot and LocalSpaceRoot.build_foot() is untouched
  (what would replace it: the footprint's ground and the room's meeting as one slope over the cell, the model seated
  on a level top the size of its base, which needs the footprint's ground to take a shape of its own); (6) the cliff
  mesh's faults with the trial on, which the wider reach made worse (cliff_face_smoke: what lies behind the top 5.1
  under it, 8 fan triangles, 12.3 of steep sheet edge unmet, a step of 3.3 in the crest at a joint): the mesh is
  built for two level floors and wants its own pass.
  **The 427 sides that are neither joined nor a face, looked into:** no way leads across them and the fall is under
  the height a face needs (10, or 16 between natural ground), so neither room's ground moves and neither builds a
  face: by the code a straight step on the cell's line, closed by the soil skirt. 269 are two dry rooms with no exit
  between, 108 have water in the pair, 27 are over the face's height and still not faced (not understood). Not a slip
  to mend in passing: it is the same table at half the height, and the largest class after the joined slopes.
  **Per place, is the complaint answered?** The Grey Mountains climb: no. Its user's two views do not change; one
  room sags a bowl towards the river and the slab under 7646 and 7647 stands (7646's side is a joined slope, item 3;
  the bake that moves the climb a row north would give the fall a free row, which this rule does not need and does
  not use). Broken Trail: partly: from the room the curtain is a slope now; from above the higher rooms' faces are
  the same. The Worn Trail tower: no. The Redhorn Pass: partly: the straight wall across the pass at 15259 is a
  bank; the tall sides lean but still read as faces.
  **Tests with the trial on, round 2:** figures_ground_smoke, ledge_smoke, ground_audit_smoke, world_surface_smoke
  pass; ground_edges_smoke fails only on the shipped bound (sag and rise 9.95 against 4 and 5); cliff_face_smoke
  fails as above and on the edge array's length (50 with the reach, 49 as shipped).

## Handoff / resume

### 2026-10-15, night run (night-ground, branch `night/ground`): not started

Too big for a night slot and a design question: the trial is still behind `INDEMMA_TALL_FALLS=1`
(src/map/terrain_facts.gd:1017, off by default), and what it needs next (joined slopes over a storey, rooms beside a
footprint, the cliff mesh's own pass, the 427 neither-joined-nor-faced sides) all sits in the ground and cliff code
(tools/found_gd/ground/ground_edges.gd, the bake) where mume-da works on FIX.178 tonight. **The user must first judge the round-2
pictures** (captures-2026-10-08/tall-falls/round2/) and say whether the trial's direction is wanted. FIX.115's ruled
edge (Redhorn Pass 15258/15263, 3.19 apart, no way between) is this record's item (5). No code changed.

### 2026-10-24, FIX.268 (branch fix/cliff-lines)

The planes stage's natural faces now stand on one wandering line (bake/face_line.py) instead of the cell line; --verify fails on a
natural face between rooms running a cell's side on its line (87 on main, 0 on the branch). See FIX.268 for what it leaves (faces toward
open land: this record's item 3; faces at water).

Capture rooms: 1017, 15279, 8444

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Room 1017 shows rolling grass with rounded mounds and a low pale ridge, no flat-topped table with sheer straight faces; 1017 also looks like a code line number from the note, and 15279 and 8444 were not captured.

Look at: the tall falls at 15279 and 8444 (and Redhorn 15258/15263): a flat-topped table with sheer straight faces

Pictures:

## Closed (2026-12-17)

Superseded by the user's later decisions and the planes stage; nothing of this record is left to build.
- The trial this record judged (TerrainFacts.tall_falls(), INDEMMA_TALL_FALLS) is gone from main: no such switch or
  function exists in src/, tools/found_gd/ or bake/ (absent already in the 2026-12-01 fresh history, aed458f614). The
  "Current triage" line pointing at src/map/terrain_facts.gd:1017 is stale.
- "Nothing natural follows a cell line" (ADR 0003): FIX.268 (done) stands the planes stage's natural faces on one wandering
  line (bake/land/face_line.py); the bake's --verify fails a natural face between rooms on a cell's line.
- The ask itself was reversed by the user afterwards. FEAT.71 (done), the user 2026-10-20: "What I sort of still wish for
  are actual straight walls, prejkestollen like cliffs and grey mountains ... this mountain could easily be such a cut
  cliff and walls" (data/overlays/massifs.json, plateaus parted by cut faces). ADR 0054, the user 2026-11-12: "crevices and
  abrupt drops without smoothing, we really need this"; bake/planes/abrupt_face.py draws a closed side between different
  land as an abrupt face, its band and profile off the cell line (ADR 0003 still stands: nothing natural on a cell line).
  The user's sheer cut cliffs are a hand list (massifs.json); the Grey Mountains climb is not on it. Closed because the
  trial switch is gone, FIX.268 keeps natural faces off the grid lines, and abrupt drops are now wanted; not because the
  table look is wanted. If the climb still reads as "a very strange abrupt block", that is a new ticket with a picture.
- The verifier's 2026-12-01 red captured 1017 (a code line number, not a room) and not 15279 or 8444. A ruled edge or a
  box outline seen at 15279, 8444 or Redhorn 15258/15263 after a bake is a new ticket against the planes stage's faces.
