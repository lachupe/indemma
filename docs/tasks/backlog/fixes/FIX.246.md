---
id: "FIX.246"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
legacy_id: "FIX.246"
superseded_by: "FEAT.272"
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.246 — fix10 round 3 analysis: water, ways, ledges, icons and decks built from room cells, not from the land
## Request

The user, after round 2 on main 941fea94e (grid ae559ef3): "We need better analysis how to fix this issues. Seem quite systematical".
This is an analysis only. No code changed, no bake run, no captures. The numbers come from data/world (ae559ef3), from bake/steps/ledge_input.gd
run on that grid, and from the code named below.

## 1. 8197 River, the flume: tilted planes, the figure in the air

**The model, end to end.**
1. The bake (`tools/water_bake.py` plan/build) joins a river's rooms by one line. Along that line the levels are flat **reaches**: one
   per room, or per stretch at one level, plus rapids of 0.25-1.0 between them. Each fine point of water gets one reach (water.bin
   runs). Each reach has one flat level (water.json `reaches`). The **steps** between two reaches are foam, cascade or fall, and only
   `named` steps are real falls. Under each reach the bed is let down by its depth, and since round 2 also under the client's sheet
   (`sheet_beds()`).
2. The client (`src/shared/map/water_sheet.gd` `WaterSheet.sheet()`, called from `water_reaches.gd` `build_chunk()`) starts every point at
   its reach's level. It then lowers each point toward any joined lower reach at SLOPE 0.3 a unit (a chamfer, 0.6 a point) and rounds
   over 2 points. Since round 2 it pins each room's stand (1.5 points round its plate's middle) at its level. A lattice quad draws the
   lowest joined sheet. A quad corner on dry land sits a little under the land (`corner_level()` and the bank corner rule), so the
   shore quads slope down from the land to the water.
3. The figure's height is `GroundHeight.reach_level(id)`, the room's reach level, which is one flat number for the whole room.

**Why it cannot hold in a gorge.** At 8197 the water is 3 to 6 points wide (6 to 12 units). The river falls 14 over about 30 points,
which is about 0.5 a point, close to the chamfer's 0.6. Beside the water the land rises 2 to 8 within one point. So:
- The sheet changes reach almost every point. 8198 to 8196 holds 30 reaches of 1 to 22 points: rapids of one point each.
- Every quad has corners in two or three reaches, or on the steep land. Its two triangles tilt steeply across the channel, which is
  the user's "tilted flat planes".
- Pinning puts the stand at the level while the points next to it ramp down by up to 1.2. The figure stands at one flat level over
  the whole room, so anywhere off the stand it hangs over a sheet that is lower.

Each round fixed one symptom: round 1 the dry bed (clamp), round 2 the stairs (pins and bed under the sheet). The cause is the model,
in which water is per-room flat reaches patched by a client chamfer on a 2-unit lattice. It has no surface of its own.

**The model that holds.** The bake writes a **water height per point** (`water_height.bin`, float16, NaN where dry, the same lattice
as height_fine) from a smoothed, monotone profile along the river line. Each cross-section is flat at the line's height there, and
the bed is carved under it (depth by kind). Named falls stay breaks, where the curtain hangs. The client draws the sheet straight
from that grid (no chamfer, no pins, no corner rule) and clips it at the shore with the land's zero crossing. The figure in water
takes the grid's height at its position (GroundHeight `water_at(x, z)`), not the reach level. Reaches stay as labels for flow,
sound and steps. A centreline ribbon is the alternative, but it fails at junctions and lakes; the grid serves both.
- Files: `tools/water_bake.py` (new `water_surface()`, written by `world_bake.write_water()`); `src/shared/map/world_surface.gd`
  (load it); `src/runtime/world/water_reaches.gd` `build_chunk()` (sheet = grid); `bake/ground/ground_height.gd` (`water_at`); the figure's
  stand in water.
- **Census, the proof.** Today: 1853 rooms of water, of them 140 steep (3 or more reaches in the room's cell, spread at least 1.5),
  399 narrow (28 or fewer of 64 points wet), and 44 both, like 8197 (265, 7719, 13997-14015, 14658, 14707, 14741, 14989-14997,
  15030-15045, 15112, 15141, 16275, 16335, 16378, 16379, 16467 ...). Of 2409 reaches, 1286 hold 4 points or fewer; 13 of 2524 steps
  are named falls. After the fix:
  - every quad's corners differ by no more than the profile's grade times the quad's diagonal (0 tilted quads);
  - the figure's height minus the water at its point is 0 in every room of water.
- Effort: 1.5-2 days (bake 0.5, client 0.5, figure 0.25, census and smoke 0.5).
- Risks: one more grid file (about 40 MB in the store unless deflated over its NaNs); lakes and the sea must keep flat levels;
  swimming and wading code that reads `reach_level` has to move to `water_at`; tests/water_sheet_smoke.gd is rewritten.

## 2. 101929 Top of a Huge Boulder: the ladder in the air, vegetation still there

**Why the hand override does not reach the hedges.**
- `vegetation` is read only by `src/runtime/rooms/map_room_view.gd` (`patch.get("vegetation")`). It scales the room's own props.
- The grass, bushes, hedges and fence line round the boulder are not 101929's. They are:
  - the surface's ground scatter of the field class over its cell (paint_classes.bin), which reads no room override;
  - the border accents of the neighbours' sides (surface.json `borders`, FEAT.67, drawn by `tools/found_gd/ground/ground_edges.gd`): 101908 is
    `FBXX` and 101917 `XBXF`, with field sides drawn as a bank with hedges.
- 101929 and 101918 are `PPPP` (a place sharing its cell), so the hand's `boundaries: rock` on 101929 has no border of its own to
  turn into rock.

**Why the ladder floats.** The boulder is a quarter strip: rect 1 x 0.25 cell, plate radius 1.8 (`stand_does_not_fit`: "part allows
1.8"). The grid down x=481 runs 7.1 (101918), 10.3, 14.0, 14.1, 13.4, 13.1, then 11.1 (101908). The top is 2 to 3 points (4 to 6 units)
wide, with no flat to stand a ladder's head on. GroundWays plans the ladder from edge points on the plates and stands it at the face's
foot. On a pillar narrower than the ladder's lean and width (1.6) its head is past the top, in the air. Class: a room rect smaller
than the pieces drawn on it.

**The user's question (101908).** 101908 Bend in the Escarpment is at (481,-104), the cell south of 101918's. It is not joined to
101929: 101929's only exit is down to 101918, and 101908 has only south and west exits. The words:
- 101908: "an escarpment the height of a very large horse blocks the way north and east", so 101908 is the low side;
- 101918: "the very edge of the escarpment ... dividing it into a lower and a higher part";
- 101929: "rises some fifty feet from the lower plains ... a severely difficult climb down unto the higher plain that lies on top of
  the escarpment".

The solve has these the wrong way round: 101918 is at 7.1, under 101908 at 10.9.

**Recommendation: yes, the 101908 squeeze.**
- Stand the boulder in the **north half of 101908's cell**, a 1 x 0.5 rect, so it is a real stand and not a 4-unit strip. 101908
  keeps the south half and its south and west exits.
- HS: 101918 at least 3 over 101908 (the escarpment); 101929 at least 4 over 101918 (the climb down to the higher plain); so 101929
  is about 7 over 101908, "fifty feet from the lower plains".
- The ladder then stands on the cell line between 101929 and 101918.
- West, south and east of the boulder are rock faces over 101908 and 101907.
- 101918 gets its whole cell back.

Also give the hand's `vegetation` 0 and `boundaries` to the surface: the scatter mask per room (paint) and ground_edges' side kinds
for the boulder's sides and the neighbours' facing sides.
- Census: rooms with a rect under 0.5 cell on either axis carrying a way piece (ladder or ledge) or a stand that does not fit
  (surface.json `stand_does_not_fit`), counted from surface.json and RoomLayout.placed_ways(). After: 0 for the named cases.
- Effort: map edit 0.25 day; the vegetation and boundaries reaching the surface 0.5 day.
- Risks: the escarpment statement moves the plain's floors (story cap); the neighbours' border accents change.

## 3. 115322 Garbage-strewn Canyon: the zigzag ledge broken

**The class: the ledge notch is one bake behind.**
- `bake/steps/ledge_input.gd` plans the ledge courses (`GroundWays.ledge_course()`) on the grid that is shipped then. The bake cuts the
  notch for those courses into the new grid (`surface_bake.notch_ledges()`).
- The client then plans its ledges again, on the new grid, and gets other ledges: other pairs, other faces, other courses. The lanes
  stand on land notched for another course, or on land never notched, as floating treads and a slab against the wall.
- The loop never converges: each bake changes the land the next plan reads.

Census, courses compared by their rooms and points:

| | only before | only after | in both | moved more than 1 unit |
|---|---|---|---|---|
| round-1 input -> round-2 input | 11 | 26 | 7 | 4 |
| round-2 input (the shipped notch) -> the plan on today's grid | 22 | 36 | 11 | 8 |

Of the 47 ledges drawn today, only 3 stand on the notch cut for them. 115303 -> 115322 (rise 7.1, now a cliff side) is in neither
input, so its lanes were never notched.

**Fix: one owner of the course.** The bake plans the ledge courses itself on its own final land: a Python port of ledge_course()'s
lanes, or the course chosen from the face the bake cut (surface_bake). It notches them and writes them to the grid's files
(surface.json `ledges`). The client draws exactly those courses and plans none. ledge_input.gd and `--ledges` are deleted.
- Check: the client's course per pair equals the bake's (0 differing, as above). Every tread is within 0.15 of the land under it
  (LEDGE_OVER).
- Effort: 1-1.5 days (port 0.5-1, client reading 0.25, census and smoke 0.25).
- Risks: two implementations until the GDScript planner is gone; the ladder or ledge choice moves into the bake too (GroundWays.plan()).

## 4. The tower east of 115363 has no entrance

**Why.**
- `src/runtime/rooms/portal_icon.gd` `build_tower()` ends with `add_door(Vector3(0, 0, -width/2), tint)` on the anchor's side (-Z).
- `build_dark_tower()` adds no door. It relies on the door modelled in the `dark_tower_foot` mesh, turned to -Z.
- The dark keep entrance model (EntranceModels "dark_keep") needs a footprint of at least DARK_KEEP_LEAST (2.5 cells). Round 2 made
  this one 10 units, so neither door reads.

**Which side:** -Z, towards the anchor. That is the west side, facing the Stone Bridge (115363's east exit to 115420): the words' "solid
wooden door blocks the way to the east".

**Fix:** `build_dark_tower()` calls `add_door()` at the foot on -Z (a wooden door: the record's words say wooden), as build_tower does.
- Census: every portal icon kind has a door or arch piece on its anchor side (a smoke over PortalIcon's pieces). Today dark_tower is the
  one without.
- Effort: 1-2 hours. Risk: a door doubled where the foot mesh's own reads (scale it to the foot's door).

## 6. 115363 Stone Bridge: rock through the deck, rails it has not got

**Rock through the deck.**
- The deck's floor is 9.9 (heights.json `fixed`). Round 2's HS.30 asks only "at least 4 over 115326", and the canyon floor came down
  to 5.9.
- The west bank 115361 is at 11.8. The land in the deck's west half and its abutment runs 11.0 to 12.0, up to 1.8 over the deck. That
  is the dark lump: the bank's land, not a prop.
- Class: a deck floor under the land of its abutment. The deck is solved from its statements and the rooms under it, and is not held
  to its banks.
- Census, land within 7 points along a bridge's line (about 0.9 cell either way) higher than its deck + 0.5: **19 of 68 bridges**.
  Among them 15265 Bridge in the Pass +4.75, 118738 +4.06, 119246 +3.06, 8088 +2.06, 14330, 8537, 110559, 115363 +1.8, 13669, 12833,
  112509, 1196, 113774, 2434, 119249, 20238, 21924, 15549, 115356 +0.61.
- Fix: in the story solve (`world_bake.py` story_begin()/keep_statements()) the deck is at least its higher bank's floor. In the
  surface (`surface_bake.py` bridge plates, gorge_features()) the abutment land is let down under the deck's line to deck - 0.3,
  never over it.
- Check: the census above at 0.
- Effort: half a day. Risk: decks raised over banks change their ramps (bridge_abutment.gd).

**Rails.** `src/runtime/rooms/map_props.gd` (about line 223) drops rails only for a natural span of rock. No words check reads "without rails
or walls". Fix: a NO_RAIL_WORDS check there. Census: bridges whose words deny rails yet are drawn with them. Effort: an hour.

**The east door** is item 4's: it belongs on the tower's west side, facing the deck.

**2026-10-26, the trial landing (bridges_under.rest_ends()).** "The bridge is still floating": once the canyon's door works were
kept to a mouth, the cut under 115363 was narrower than its cell and the deck's ends stood over the cut's falling sides. A deck now
rests on its banks: on a side whose land just outside meets the deck (END_MEET 1), the dry land within DECK_REST (4) of that side
rises to DECK_CLEAR under it, never on a portal door's threshold (doors.threshold(); a 4-unit ring round the door's point broke
verify at 17694 north and 115326 west). On release 6 the east end rests (11.7 under 11.83). The west end still crosses the canyon
floor (about 6.4), where 115326's door to the Narrow Passage stands; how that end should meet the land is still open.

## 5. What is systematic, and the order of work

Items 1, 2, 3 and 6 are one class: **geometry built from room cells and the solve's numbers, not from the land that is there.**
- Water is a flat level per room, smoothed afterwards by the client.
- A way piece stands on plate edge points of a 4-unit room.
- Ledge lanes are planned on the previous grid.
- A deck is solved apart from its banks.
- Overrides on the room (vegetation, boundaries) do not reach the surface, which now draws the ground.

Each fix so far patched one symptom on one side of a split owner: the bake writes, the client re-plans. The rule to adopt: **what is
drawn on the land is decided once, in the bake, on the bake's final land, and shipped as data. The client draws it.**

Order for the laptop session (each with its census as the gate):
1. Decks held to their banks, rails by the words, the dark tower's door (items 6 and 4, half a day; small and independent).
2. Ledge courses owned by the bake (item 3, 1-1.5 days). This removes the one-bake lag. Do it before any other land change, since
   every rebake breaks more ledges today.
3. The water height grid (item 1, 1.5-2 days). This also retires sheet_beds(), the pins and the corner rule.
4. 101929 into 101908's north half with the escarpment statements, and room overrides (vegetation, boundaries) read by the surface's
   scatter and borders (item 2, 0.75 day).
5. One release bake (twice), the found refresh, and the censuses above recorded before and after.

## Result and handoff

Status then: needs-decision (the coordinator and the user choose the order). No code changed.

## Where round 4 stands (ladders and ledges only; the user: "Try to fix exactly ladders and ledges and we will see")

Rule: everything stands on the standing surface at its own point, never on a room's level.
- [x] Step 1, ladders (client, tools/found_gd/ground/ground_ways.gd): `land_stages()` puts each ladder's foot on the ground just in front of the
  face found on the land, and its top at the rim on the ground there. Stages over LADDER_MOST rest on stone ledges against the face
  (`GroundWayBuilder.climb_on()`). `meet_floor()`'s fallback is on the ground, never in the air. `local_faces()` fixes a real bug: the
  faces were not reversed with the local profile where the drawing room is the pair's upper id, so ladders stood mirrored along the way.
- [x] Step 2 (code), ledges owned by the bake: WorldSurface reads data/world/ledges.json, `GroundWays.between()` draws the shipped course or a
  ladder (never plans at load; `MapLayout.plan_ledges` is set only through `BakeLoad.load()` by bake/steps/ledge_input.gd, FIX.322), and world_bake ships `--ledges` as
  data/world/ledges.json.
- [x] Step 3, contact census: `tools/way_contact.gd`. Before (ae559ef3, the old client): way ends off the land 51 of 1170, ladder ends
  off 127 of 1090, ledge treads off 21 of 877, ways off 97 of 585. On the client plan the planner itself breaks: 131 of 830 lane
  stretches steeper than a lane. Of the 48 courses planned on stage A's land, only 7 are whole zigzags; the rest have lanes that stay
  at the foot and one stretch up the whole face (110245: 3.7 in one stretch).
- Rule added: a broken course is neither notched nor shipped, and the client climbs that face by a ladder. Shipped treads are seated
  on the land at their points.
- [x] Step 4, release: stage A, then 48 ledges planned (7 whole), then stage B twice with the same sha: height_fine.bin
  3d86908667bce0d27e0da497833481785f5f9c7a453524bf508288fbd9bccc7d, ledges.json 468d650e...; --verify ok; found refresh 0
  entries; found_fresh and architecture ok.
- Census after, all within 0.1 of the land: way ends 0 of 1170 off, ladder feet and tops 0 of 966, ledge treads 0 of 95, steep lane
  stretches 0 of 90, ways off 0 of 585 (before: 51, 127, 21, 97 off). Drawn: 483 ladders, 64 flights, 33 paths, 5 ledges.
  101929, 115322, 8551 and 8669 now 0.00; before 8669/8670 5.97 (ladder top), 8551/8563 3.15 (foot).
- [x] Step 5, the ledge planner on the bake's land (2026-10-25, branch fix/zigzag-ledges; FEAT.103, the user: "Zigzag was supposed to
  be walkable"). Why the courses broke, on the current trial's stage-1 land (release-bake.cbKksG/land, 45 courses, 15 kept): the old
  shelf search put each tread a fixed width aside of the way's line and seated it on the land there. Where the face turned or a spur
  stood beside it the offset left the face (12 courses: a jump of several units in one stretch, the tread on the plateau or at the
  foot); elsewhere the tread followed the land down its slope (18: small backward steps). Both fail read_ledges()' ledge_whole()
  (a stretch over LEDGE_STRETCH_MOST 0.8 a unit), so they were ladders. The stage-1 faces are mostly the planes stage's cuts: a rise of
  4-11 units within half a unit of the line, the cut line wandering off it.
  Fix (GroundWays.zigzag(), ledge_course() on the land): ledge_band() finds the band either side of the line where the face stands
  whole (at each offset the land rises through the foot's, the middle's and the top's height, read from LEDGE_BACK 6 before the foot,
  past a dip at the foot); the lanes zigzag only within it, centred on it, as long as it allows (LEDGE_LANE_LONG at most), as many as
  the rise asks at LEDGE_LANE_GRADE (LEDGE_LANES_MOST 8); each tread at its PLANNED height on the face, LEDGE_SHELF_IN into it past
  where the land reaches that height and the land there within LEDGE_HOLD under it, so every lane rises evenly and the notch (which
  only cuts) cuts it level into the face. No band, too many lanes or a tread over air: no course, a ladder.
  Counts on that land (ledge_input.gd, the same map and land): main's planner 44 courses, 14 whole; this one 42 courses, 42 whole; the
  other 2 (111427|111428, 8589|8590) a face 1.5-2 units wide at most, ladders. Test: tests/zigzag_ledge_smoke.gd (fast).
  Not ledges and so unchanged: 115303/115322, 101929, 8551, 8669 are chosen ladders, not broken courses (choose()): 115322's and
  8669-down's faces are sheer cuts (7.0 up in half a unit) with no ledge words, 101929 a hand's ladder, 8669-up the words' ladder,
  8551 a 36.7 rise with rooms too narrow. A zigzag at 115322 would need the hand (a `ways` kind for a ledge, none exists yet) or a
  rule carving ledges into sheer cuts: the user's choice. Contact census (way_contact.gd) on a notched bake: the next trial.
- [x] Step 6, a hand's ledge (2026-10-25, branch fix/zigzag-ledges). The user, on the choice above: "let go with hand setting for
  now". A `ways` kind "ledge" (RoomWays.KINDS; in its own room, where the way is not over the ground, a slope: RoomWays.OWN_KIND):
  GroundWays.choose() takes the hand's ledge up the way's face on the land however sheer the face or narrow the rooms (no face on the
  land: the profile chooses, as with no hand). The bake's planner reads it through RoomLayout.placed_ways() (bake/steps/ledge_input.gd),
  so the notch carves the lanes into the cut. Hand (data/overlays/readings.json): mume:10249548 (115303 At a Twisted Tree) `ways`
  down "ledge", mume:4366167 (115322 Garbage-strewn Canyon) `ways` up "ledge". Undo: drop both entries.
  ledge_input.gd on data/world (shipped land, not stage 1): 45 courses (44 before), 115303|115322 one of 22 points, its steepest
  stretch 0.50 a unit (whole). Test: tests/zigzag_ledge_smoke.gd (hand_ledge()). Needs the bake: until data/world/ledges.json ships
  the pair's course the client draws it a ladder (GroundWays.between(): "no shipped ledge").
- Step 6 baked (2026-10-26, land/trial-next-2026-10-26): the release bake's ledge courses include the hand's 115303|115322 (see the
  landing's report); stairs_smoke no longer looks for "ledge" among the rooms' ways (RoomWays.OWN_KIND makes it a slope there; the
  ledge is zigzag_ledge_smoke's).
- Next (not done): a bake landing where a ladder's rim is not at the upper floor (63 ladders end more than 1.0 under it, the rest
  walked: see contact_after.json `no_rim_rooms`).

Commands (fix10 worktree, nice 19, T=/home/aza/mume/storage/height-field/fix10):
  ./run.sh --headless --no-header --script tools/way_contact.gd -- --map=/home/aza/mume/adra.xml --out=$T/round4/contact.json --rooms=101929,115322,8551,8669
  $T/round4/release.sh a   # stage A + ledge_input.gd -> $T/round4/ledges_A.json
  $T/round4/release.sh b   # stage B twice (b1, b2), sha in $T/round4/b1|b2/sha.txt

## Decisions and evidence

- **Decision 2026-10-25, the user: "let go with hand setting for now"** for 115322 (Garbage-strewn Canyon, the zigzag ledge). A worker
  is building a hand "ledge" way kind on branch `fix/zigzag-ledges`. FIX.246 is in progress (the tracker has no in-progress status: status open, owner set to the branch).

Stale 2026-11-29: written before the ground rewrite and the openings work; what it names may no longer happen. FEAT.272 S1 (the census of every way up and down) re-checks it; not deleted.

## Superseded 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): a rewrite replaced the cause. Evidence: ticket says "Stale 2026-11-29: written before the ground rewrite"; analysis only, no code; re-check via FEAT.272 S1.
