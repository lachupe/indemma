---
id: "FIX.795"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9f418fe199f6 2026-12-10"
stage: "shots"
branch: "fix/way-openings-795-ab"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.795 — One record per way up or down decided once in the bake; the game only draws it (holes, arrows, arrival; root cause 2026-12-02)
- kind: fix
- priority: P1 (proposal). It is the source of the largest standing group of "exit up/down" reports (FEAT.272's 60+ children) and of
  three census classes that sit at 1130 / 835 / 328 rooms as report-only bands.
- size: L (five steps, each lands on its own with a bake; steps 1-2 are the refactor, 3-6 are rules on top of it)
- parent: FEAT.272 (this ticket is its S2/S3/S4 done as one refactor instead of a study plus per-room fixes)

## Problem

A way up or down is decided by two programs that only partly agree, and measured by a third.

1. **The game places the way.** `tools/found_gd/layout/room_layout.gd` `placed_own()` (lines 243-403) picks one of eleven branches, in a fixed
   order: a way over the ground (`GroundWays.plan()`), a ladder off a deck (`off_deck_way()`), the bake's cave spot
   (`CaveShellFile.way_spot()`, only when the kinds match), `linked()`, described / toward / default corner, `inside_stand()` /
   `shorter_walk()`, the bake's plate spot (`RoomGround.opening_spot()`), the turn toward the far room, a hand's `exit:<dir>`, `arrange()`.
   Then `one_drawer()` decides which end draws, and at build time `CaveShellWays.seat()` and `RoomWaysBuilder.way_floor()/sunk()` move it
   again on what is drawn.
2. **The bake cuts the hole.** `bake/vertical_ways.py` ("RoomWays and RoomLayout, mirrored") and `bake/cave_shell/rooms.py spot_ways()`
   re-implement a subset of those rules in Python and cut the land's plate, the cave's floor and its ceiling there. Both files list what
   they do not mirror: a hand's place, ways over the ground, off-deck ladders, stairwells of two ways, `arrange()`, catalogue wall depths.
3. **The census is a further copy.** `tools/vertical_ways_census.py spot_of()` recomputes spots instead of reading what the bake wrote,
   has no `linked()` for cave rooms and sizes an unknown kind as a 1.8 x 5 flight.

Whenever a way takes a branch the bake does not mirror, the hole and the piece are in different places, or the hole has no piece. Seen:

- **119261** (MAPEDIT.1263, REQ-70): after the hand move the pair 119261 down / 119256 up stands side by side on storeys -3 / -4. The bake
  cut a slope's hole in 119261 at [2.4, 3.9] (cave_shell.bin `ways`). The game takes the GroundWays branch: one "steps" piece owned by
  the lower room, between two points 1.6 inside each rectangle. 119261 shows the hole and nothing in it.
- **109292** (REQ-24): the same branch for 109292 up / 109291; the bake cut a ceiling hole at [0, -4.1]; the game's steps lie inside the
  cave's rock wall (the shell keeps 2.9 of rock on a closed side). "No ladder, no rope, nothing".
- **5594, 14554** (REQ-08, REQ-10): the hole was every grid triangle the box touched: a straight-edged void a unit larger than the stair.
  FIX.779/780 (landed 12-01 23:28, after the pictures) rounds and lines it; the game's rectangular stair well still stands inside a
  wider opening made by another program.
- **118893** (MAPEDIT.1260), **14640** (REQ-74): the arrow is a label at the room's flat floor + 0.35 (`MapRoomView.build_vertical_exit()`);
  nothing puts it over the cave ground that rises to the wall, or over a lake's surface. The census reports 118893's arrow at
  [-4.1, 6.7]; the bake's own record says [4.1, 4.1].
- **11426** (REQ-13): a one-way climb to a room in another frame is placed by the rectangle alone (toward side, `inside_stand()`): two
  poles in a field beside the castle. No rule input says where a wall, face or model is.
- **667** (MAPEDIT.1296): the user's decided bridge rule (FEAT.272 S4, 2026-11-30: a ladder beside the deck at the end nearer the lower
  room, foot on the bank or a pier) is not in the code; `RoomWays.THROUGH_DECK` / `off_deck_way()` hang it at the middle of the deck's
  side and read the ground at one point, so it can hang in the bank's rock.
- **7211** (REQ-63): plate rim 1.99 < the 2.65 an opening needs: "nowhere", the way at the plate's middle, and the opened door shows no
  opening (FIX.430's class, open since 11-10).
- **Arrival** (REQ-28, 29, 30, 48, 82): `Walker.spot_in_room()` is the rectangle's middle + 3 units toward the side, then
  `StandClear.clear()` treats every mesh bounding box (a tree's crown included) as solid and moves the figure up to 7 units to the first
  free ring point: a corner. It reads only the room's own meshes (not a neighbour's village model) and knows no stand zone in a long room.

## Why it was possible

- The opening has to exist before the land and the cave shell are made, but the rules lived in the game. Instead of running the game's
  rules in the bake (as `bake/steps/bake_edges.gd` already does for the edge table), FIX.606 and B10b/B10c copied them into Python.
- No contract joins the two sides. `tests/test_cave_shell_ways.py` tests the mirror against itself; ways_ends / stairs / ways_toward
  smokes test the game against its own floor plane. No test says "the piece drawn stands in the opening cut".
- The game keeps a fallback for everything (`if str(placed.get("way")) == kind ... else placed = {}`), so a disagreement is silent.
- A way's inputs are the room rectangle and its exits only: no face, wall, model, deck side or water surface is an input.
- The census bands are report-only with ceilings in the hundreds, so a wrong way never fails anything.
- Arrival is derived at run time from the rectangle and bounding boxes; the way in itself (door, gap, stair head) is not an input.

## Why it was hard to fix

- FEAT.272 has been the epic since 2026-11-13; its plan (census, rules in the bake, openings, bridges) was never scheduled. In its place
  one rule at a time moved: FIX.606 (plate spot), fec79f97e B10b (shell shaft), aa3cf085d B10c (linked), FIX.725 (level ground under a
  footprint), FIX.779/780 (rounded opening), FIX.764 (turn toward, with `REACH_CELLS` copied; a level apron). Each is right for its
  branch and each adds to the mirror, so the next unmirrored branch shows as a new bug in another room.
- A map edit changes the branch without anyone seeing it: MAPEDIT.1263's move turned a stacked way (mirrored) into a beside way (not).
- The instrument disagrees with the bake, so "arrow buried: 835 rooms" could not be used to find or prove anything.
- Most fixes "need a bake to show" and went to shots unseen; MAPEDIT.1260 ("Not staged: needs a code fix") and MAPEDIT.1296 (no outcome
  at all) reached the user's acceptance page on the triage note.

## Solution

One record per end of every vertical way, written by the bake, read by everything else. No placement rule runs in the game.

1. **The record and its writer (the refactor's core).**
   - New GDScript bake step `bake/steps/bake_ways.gd`, run right after `bake_edges.gd` on the final layout and hand layers. It calls the
     game's own rule code once per pair (today's `RoomWays.way_of()`, `RoomLayout.placed_own()` branches, `GroundWays.plan()`,
     `one_drawer()`), so the rules exist once, in GDScript.
   - It writes `data/world/ways.json.gz`: per pair `{key, kind, look, material, source (hand|words|flag|terrain|rule), branch,
     drawer, hidden, door}` and per end `{at, facing, size, footprint (polygon in room units), opening (polygon, or none), reach,
     support {kind: face|wall|model|deck_side|tree|none, at, normal}, arrow [e, n], arrive [e, n]}`.
   - New `bake/way_records.py`: the ONE reader/adjuster for Python stages (`read()`, `fit_on_plate()`, `seat_in_hollow()`, `write_final()`).
     The planes stage grows a plate from `opening`; the cave shell cuts `opening`, levels `footprint`, and seats a way up; each writes the
     adjusted spot back through `write_final()`. Heights (`arrow` h, `arrive` h) are filled last from the made surfaces: the highest drawn
     top within the opening's ring (cave ground, land, water sheet, deck) + 0.35.
   - Delete: the rules half of `bake/vertical_ways.py` (rules_spot, placed_by_rules, shell_anchor, place_*, inside_stand, shorter_walk,
     linked, turned_toward and the mirrored constants), `cave_shell/rooms.py spot_ways()`, the `ways` block of the shell header, the plate
     rows' `openings`, and `spot_of()` in the census (it reads the records).
2. **The game reads the record.**
   - `RoomLayout.placed_ways()` becomes `WayRecords.of(catalogue).ends(id)`; `placed_own()`'s branches, `arrange()`, `CaveShellWays.seat()`'s
     move, `RoomGround.opening_spot()`, `CaveShellFile.way_spot()` and `RoomWaysBuilder.sunk()/way_floor()` re-seating are deleted from the
     runtime (the rule code moves under `bake/steps/` or a `bake_only` folder that `tests/architecture_smoke.gd` forbids the runtime to call).
   - A hand's `exit:<dir>` place and `way_models` are inputs of the bake step (branch "hand"), no longer a runtime override. The editor
     marks a changed way "shows after the bake" (the user sends map edits; live preview ranks low).
   - `RoomWaysBuilder.shape()` builds the piece's well from the record's `opening` polygon, so the piece and the hole are one outline;
     `MapRoomView.build_vertical_exit()` puts the arrow at the record's `arrow`.
3. **Beside pairs under rock (119261, 109292).** In `bake_ways.gd`, a pair in a cave shell frame whose rooms stand side by side takes
   branch "side passage": the way's head and foot at the shared side, the opening on that side, the piece (slope or steps, as the kind
   says) owned by the lower room AND its upper landing drawn in the upper room. The shell stage opens the rock along the footprint
   (a ramped passage through the wall between the storeys) instead of a floor hole in a corner. A drawn piece never lies in rock.
4. **Supports (11426, 667, bridges).** Kinds that are climbed (climb, ladder, rope, rope_ladder) must have `support != none`. The step
   looks, in order: a hand model or entrance model of the room or the far room's frame front; a cliff or wall face of the room's sides
   (side records); a tree; a deck side. It moves the way to the support (foot against it, facing it). With none within the room it
   changes the kind to a free-standing one (stairs/slope by region) and records `branch: "no support"`. Bridges: the S4 rule as decided
   (ladder beside the deck at the end nearer the lower room, foot on the bank or a pier, the ladder's whole line tested clear of the
   land; through the deck only when words name a hatch or hole). `THROUGH_DECK` and `off_deck_way()`'s middle-of-side rule are deleted;
   the ADR FEAT.272 asked for is written with this step.
5. **Openings on land (7211) and doors.** A way down on a plate that cannot hold the opening: the planes stage grows the plate (as FIX.606
   does for natural rooms) for every plate class, or the step chooses a kind with a small opening (hatch 1.1 x 0.95) and records it;
   "nowhere" becomes a bake error, not a spot at the middle. A way with a door: the record carries `opening`; opened, the game shows that
   opening (dark throat + piece), shut or hidden, the leaf over the same outline. This closes FIX.430's rule for every room.
6. **Arrival (class I).** `arrive` per way in: for a vertical way, a step off its head/foot toward the room's stand point, outside its
   footprint; for a side, a point inside the gap/door of that side (the side record's crossing, or the model's door for an instance or a
   sized gate), 2-3 units in, moved along the walking line only. `Walker.spot_in_room()` reads it. `StandClear` keeps only a last-resort
   nudge of at most 1 unit and uses trunks (a model's catalogue footprint radius), never crown boxes, and also the neighbours' models that
   reach into the room. A room larger than a cell gets one stand zone (PlayZone) for everyone who arrives (REQ-82); the village model at
   12216's north side is sized to its cell by the same check (REQ-48) or the size request is done as a hand line.
7. **The census becomes the gate.** `tools/vertical_ways_census.py` reads `ways.json.gz` and the made meshes only. Its three bands turn
   from report-only into ratchets that fall to 0 with steps 2-5 (the user's word is needed to set them as failing).

Order: 1 and 2 together (one package, one bake; no visible change wanted: the records must reproduce today's spots for the mirrored
branches, proven by a diff of spots before/after). Then 3, 4, 5, 6 as separate packages. 7 with step 2.

## Contract tests (rules, not map state)

- `tests/test_way_records_contract.py`: every visible vertical exit of the map has exactly one record; every record's `drawer` is one of
  its ends; no Python file outside `bake/way_records.py` and no GDScript under `src/runtime` computes a way's spot (a forbidding grep
  ratchet at 0, like `tests/test_opening_spot_contract.py`, which it replaces).
- `tests/way_piece_in_opening_smoke.gd` (map tier): for every built way, the piece's footprint lies inside the record's `opening`
  (way down) or under its ceiling opening (way up), within 0.2; and the made ground/shell has no triangle inside the opening and no
  opening without a record. This is the test that would have caught 119261, 109292, 5594.
- `no piece in rock`: a way's piece has clear hollow (shell field depth >= 0.3, or land below it) along its whole run.
- `arrow shows`: the record's arrow point is at least 0.2 over every drawn top (ground, cap, water, deck) within 1 unit.
- `climbed ways lean on something`: a climb/ladder/rope record has a support within 0.5 behind it; a deck's ladder line is clear of land.
- `arrival`: every way in has an `arrive` point; it lies within 4 units of its way in, on walkable ground, outside every model
  footprint (own and neighbours'), and not within 2 units of a room corner unless the way in is there.
- Unit: `bake_ways.gd` on synthetic layouts for each branch (stacked, beside on land, beside under rock, deck, other frame, hand, hidden).

## Verification on the user's rooms

After each step's bake, `tools/verify_tickets.py capture` (daylight or lit, low side angle AND play camera), judged on the whole room:
- step 2: 5594, 14554 (the stair fills its rounded opening, no void, no second square); 118893 (arrow clear of the lip from the play camera).
- step 3: 119261 (a slope or stair going down east into 119256, as the user asked), 109292 (a visible way up toward 109291).
- step 4: 11426 (the climb stands against the castle wall), 667 and two more bridges with a way down (ladder beside the deck, on the bank,
  nothing in stone), 8537 (the existing off-deck ladder).
- step 5: 7211 opened and shut, 12926 opened (FIX.430), 518 (FIX.524).
- step 6: walk into 106813 from the south, into 107213 from each side and out of its hut north and east, out of the village south into
  12216, and along 8536 with a second figure; `tools/arrival_spots_probe.gd` over those rooms.
- 14640: the down arrow shows over the water.

## Covers

| Item | Room | What |
|---|---|---|
| MAPEDIT.1260 | 118893 | arrow down under the rock lip |
| MAPEDIT.1263 | 119261 | slope/stair down east missing |
| REQ-70 | 119261 | bare opening down |
| MAPEDIT.1296 | 667 | ladder beside the bridge, all bridges |
| REQ-08 | 5594 | square opening round the stair down |
| REQ-10 | 14554 | exit down broken / unfinished |
| REQ-13 | 11426 | exits up not attached to the walls |
| REQ-24 | 109292 | exit up a bare opening, no ladder or rope |
| REQ-63 | 7211 | exit down does not open |
| REQ-74 | 14640 | exit down not marked, no arrow |
| REQ-28 | 106813 | arrival in the south-west corner |
| REQ-29 | 107213 | arrival in the south-west corner |
| REQ-30 | 107213 | leaving the instance: north-east corner |
| REQ-48 | 12216 | arrival inside the village model (see Not this class for the size) |
| REQ-82 | 8536 | long room: one zone for arrivals |
| MAPEDIT.194 | 543 | character stuck in the up exit (ladder) |
| MAPEDIT.235 | 113715 | climb up then jump down |
| MAPEDIT.270 | 1983 | exit down flickering (piece vs hole) |
| MAPEDIT.344 | 17445 | stone circles marking exits down |
| MAPEDIT.465 | 12353 | up and down exits apart, nothing joining |
| MAPEDIT.711 | 16350 | stair too big for the room |
| MAPEDIT.729 | 5047 | stair kind from the words (cracked stair) |
| MAPEDIT.738 | 5407 | arrival at the very edge, in the air |
| MAPEDIT.740 / 741 / 742 | 5425 / 5424 / 5426 | no openings toward the stairs; secret stair needs a leaf |
| MAPEDIT.767 | 12335 | exit down not drawn |
| MAPEDIT.930 | 120941 | huge stair down under a flying grass piece |
| MAPEDIT.934 | 2733 | lands exactly in the tree |
| MAPEDIT.978, MAPEDIT.1285 | 14532 | ladder / way plate flickering |
| MAPEDIT.1181 | 5620 | stone too small for the hole down |
| MAPEDIT.1240 | 113001 | standing in the boulder on arrival |
| MAPEDIT.1291 | 13189 | ruin over the exit down, dark opening |
| FIX.430, FIX.524, FIX.764 (ways part), FEAT.272 S2-S4 | 12926, 518, 60837 | same source; closed by steps 2-5 |

(The open map edits were found by title in `tools/task_index.py list --kind=mapedit`; the coordinator should check each against its
picture before assigning. MAPEDIT.199, 759, 772, 796 and FIX.371, 518, 523 are FEAT.272 children of the same kind if still open.)

## Not this class

- REQ-48 (12216), the words "the village icon is too big, scale it down a little": a size request for the village model (layout/sizes
  class K); the arrival contract in step 6 would flag it, but the scale is the user's ask.
- REQ-82 (8536): new information from the user (a rule for long rooms); taken as step 6's stand zone, not a defect of today's code.
- REQ-08 / REQ-10 / REQ-24 / REQ-70, the straight-edged void itself: already fixed by FIX.779/780 (landed after the pictures); they
  stay here only for the piece-in-opening contract and their pictures.
- MAPEDIT.1213, 1214, 1220, 1221, 1102, 512 ("place this room above / below the exit"): plain layout moves (class K); but each move
  can switch a way's branch, so they should be verified with the step-2 contract test.
- MAPEDIT.1260's and 1296's arrival on the acceptance page unverified: the pipeline analyst's cause (the triage note).

Slice 3 (2026-12-10, after pkg22bake's gate): the land foot is the old sink's rule, nothing wider. The first version put a foot on the
land for every drawn way of a surfaced world room and sampled the world field (GroundHeight.at()); the game had sunk only openings down of
the kinds hole, trapdoor, ladder, rope, rope ladder, stairs and winding stair, without a hand height, onto the room's drawn relief
(TerrainFacts.relief_of() and land_edge(), GroundHeight.room_drawn_at()). The world field differs from the drawn relief by metres in places, so 15
openings of the block stood off their ground (8469 down -7.88) and Shady Place's way 0.54 over it. WayHeights.on_land() and
lowest_ground() now take exactly that rule. The seat step runs on the release folder after stage 2, so the relief it reads is the drawn one.
Not from this branch (red on main too): stairs_smoke --map's six (112485, 2735, 111170, 100835, 100525, 101440; FIX.1047 listed 11 on
main), ground_height_smoke's floor_of() of water rooms and room 761's storey -1 floor.

Slice 4 (2026-12-10): stairs_smoke's six (FIX.1047) and ground_height_smoke's two main reds fixed on this branch. FIX.1047 has the
six. ground_height_smoke part e: room floors now come from the baked layout (GroundHeight.room_floor() reads the record), so with no
trial bake the check reads the data's own fine grid (made-up only where the data has none), and the upstairs entry check reads
baked_floor(), the function that reads the entry, on a room no atop, deck or fixed floor decides.

Slice 5 (2026-12-10, pkg22-r3 reds): a way's land foot is seated on GroundHeight.drawn_floor(), the one reader of the drawn ground
in a room (the world field for a surfaced room, its relief and land edge otherwise; DrawnGround's surfaced branch calls the same
surfaced_floor()), and only where the room has relief, as the old runtime sink did. Before, the bake read TerrainFacts' relief, which
is empty for the block's surfaced grid floors, so they got no land foot. ways_on_ground_smoke and ground_height_smoke part e read the
same drawn_floor(). Probe on main's bake: 419 sunk ways get land feet, 757 stay on their plane; the block's holes are land, 112485
(no relief) is not. 112485's stairwell overlapped the people spots: WayRules.inside_stand now keeps the spot RoomWays.clear_of_people()
refuses, the check RoomWays.fits() already made.

## Handoff / resume

Updated: 2026-12-02 (coordinator)
Commit: none (filed from the root-cause run; analyst notes storage/rootcause-2026-12-02/findings/updown.md)
Implemented: nothing yet; this record is the analyst's ticket as written.
Validation: none yet
Next action: the coordinator assigns a session; the Covers map edits point here.
Blockers / unverified: the analyst marked which backlog additions were found by title only; check them before closing any.

Slice step 3 (branch fix/side-passage-795, 2026-12-03): a way between two cave shell rooms side by side on two storeys takes the branch
"side passage" (WayRules.side_passage(), GroundWays.passage()): one straight ramp, foot in the lower room and head in the upper by their
shared side, no steeper than PASSAGE_GRADE (the foot steps back into the lower room), the piece a path for a slope, else steps. The lower
room's storey must hold the whole ramp clear of its other rooms (GroundWays.passage_open()), else the pair keeps its plain way over the
ground (left for step 4: a room under the upper room leaves no rock for a ramp). The lower end draws the piece; the upper end draws its
landing, the stretch its own storey holds clear (a cave draws one storey), or its arrow alone. Every record carries `branch`; a side
passage's ends carry `passage` (the stretch that room's storey opens). The cave shell reads only that (way_records.shell_passages() ->
Place.passages): the passage's hollow (field.passage_hollow()) and its ground and roof ramped floor to floor (mesh.ramped(),
out_of_water()); no hole is cut for it; a hidden one stays rock. Tests: tests/test_cave_shell_ways.py SidePassage,
tests/way_placement_smoke.gd side_passage_checks(). Needs the package bake to show.

Slice step 4 (branch fix/way-supports-795, 2026-12-03; ADR 0228): a climbed way (climb, ladder, rope, rope ladder) names what it stands
against in its record (`support` {kind, at, normal}), WayRules.lean() run in placed_own() after arrange(): a hand's or an entrance's model,
or the far room's frame front beside the room (11426: the castle's claimed cells north of it); a face of the room's sides (rock or stone,
every closed side of a cave shell room); the tree a room up a tree stands in; a deck's side. A way not against its support is moved to it
(RoomWays.place_against(), back to it); with none it takes a walked kind (stairs where worked, else a slope) and `branch` "no support"
(`climbed` the kind it was). A column (a linked way down, a well's post) takes its partner's support. Ways over the ground carry theirs
from the plan (a ladder up a land face, a rope from a deck). Bridges (FEAT.272 S4, RoomWays.deck_mode()): a ladder beside the deck at
its end on the bank (GroundWays.deck_ladder(): past the deck's edge, its foot on the bank where the land under its line is no higher,
else a pier), through the deck only for hatch/hole words, a flight on the bank for named stairs; a hand's bare point chooses the end
and edge (667). THROUGH_DECK, beside_bridge(), off_deck_way() and the game's off_deck readers deleted (facts forbid). Step 3's
leftover pairs: branch "climb at side" (a ladder against the lower room's shared side, the upper its arrow; a one-sided exit draws its
own end). The shell's seat keeps a climbed way up against its rock (bake/cave_shell/ways.py lean_back()). Tests:
tests/test_way_supports.py, tests/way_placement_smoke.gd lean_checks(). Needs the package bake to show; look notes for B2 step 2 in
<storage>/caves/fix795s4/STATE.md.

Slice B2-1 "the mouth" (2026-12-03, branch fix/way-mouth-795): one drawer of a way's end, WayMouth (src/runtime/rooms/way_mouth.gd,
facts.json way.mouth): natural rooms get an irregular dark ring (the shell's ring generator in GDScript), 5-9 rim stones open toward the
mouth, a knotted rope from a spike for a natural hole/climb (up: out of the roof, no rock block), an arrow on the floor at RoomWays.mouth();
rough and built rooms keep the straight kerbed well; shell_cut ways get no second well. GroundWayBuilder.mouth() and WayBuilder.throat()'s
dark take the ring. Row shell.batches (packing.LINING_PARTS). Not done: B2 step 2 (the pair as one object), a way up's roof opening in
rooms without a shell (RoomCeiling's), side ways' rim (Mesher.rim()). Needs the package bake and a picture round.

Slice step 5 (branch fix/way-openings-795, 2026-12-03): a way down whose land plate cannot hold its own opening takes the small kind
(WayRules.SMALL_KIND, a trapdoor's 1.1 x 0.95 hatch) where that fits, recorded `small_kind` (the kind it was); a climb freed to a flight
on a plate (step 4's "no support") is fitted again. One that fits nowhere keeps its own spot (never the plate's middle) and is named by
bake_ways.gd; past tests/way_plate_ratchet.json (13, only falls) the bake stops (exit 3). On the stored world: 122 ways down
fitted nowhere before; now 159 take the small kind and 13 fit nowhere. Growing the planes stage's plates was not done:
it is FIX.731 (reverted 11-30: the core growth cut the land), which the ratchet's 13 wait on. A way down's lid lies over exactly its
opening (RoomWays.hatch() reads RoomWays.hole(), the throat's outline, uncapped; the record's `opening` is it + OPENING_MARGIN; facts
row way.opening). A hidden way down shows its cover over the same outline until found (RoomExits.cover_until_found()); found, the cover
goes at once and the lid is hung. Tests: tests/way_openings_smoke.gd (fast), tests/door_ways_down_smoke.gd (map). Needs the package
bake to show.

Slice "one height per pair" (2026-12-10, branch fix/795-way-records, Bug Fixes session; covers FIX.1047, FIX.725). Design, Fable as
adviser (its advice kept with the bug hunt's notes in storage): a way's foot is its own room's drawn floor at its spot, its top is the far end's foot;
one number per pair, written on both ends by one late pass of the bake (bake_ways.gd beside --seat=ground, release.sh step 8, final
land, after the cave shell's set_shell()), merged by bake/way_records.py. The record carries `floor_rise` (foot over the room's floor
plane, signed, every drawn end) and `reach` (foot to the far foot); WayShape.reach_of()/top_of() only read them, no defaults. Cross
frames: the far foot through RectIndex.room_transform of both rooms, never floor_gap; independent frames or a gap outside 0.3..2 storeys
take the storey, recorded `reach_by: "storey"`. Deleted: the game's sink (RoomWaysBuilder.sunk/way_floor/view_ground, WAY_SINK and its
readers), the LEVEL_HEIGHT fallbacks (far_ways.gd, walker.gd), WayRules' own reach writers. Step 1 (probe of FIX.1047's reds through
the transforms) first.

Slice "one height per pair", built (2026-12-10, fix/795-way-records): tools/found_gd/ways/way_heights.gd (WayHeights.row_of) is the one writer
of a drawn way end's `floor_rise` (foot over its room's floor plane: the shell's for a seated cave way, the land's lowest point under
its opening for a surfaced world room, its spot's own height, else 0; `foot_by` names which) and `reach` (foot to the far end's foot,
both measured in the near room's frame through RectIndex.frame_in, so a scaled miniature keeps its own units; `reach_by` pair, or
storey when the frames are unrelated or the gap is outside 0.3..2 storeys, or hand). Written by bake_ways.gd file_of() (stage-1
land) and again by --seat=ground on the final land (release.sh step 8, merged by way_records.put_heights()); the rules path
(RoomLayout.placed_ways, made-up maps) runs the same row_of(). Deleted: RoomWaysBuilder.sunk/way_floor/SUNK_*, WAY_SINK and its
three readers, the reach writers in WayRules, reach_of()'s defaults. Probe of FIX.1047's reds on main's bake through the pass:
1055 up 6.56 (pair, was 4.50), 101440 up 2.30 (pair, a miniature), 100525 4.57 (pair), 2735 4.60 (pair); the rest are world rooms
over a space set a fixed storey below zero (10 to 18 m under the land), which take the storey from their own foot. Not done: a cave
way down's foot from the shell's floor (floor_rises() writes ways up only), FIX.1042's south half.

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-08, request e0fd7808c8cf245a9ca3bfb38bb7e9c2, 2026-12-01 20:41, room A Granite Passage (5594): "exit down is quite broken. square opening around the exit down. stair is ok"; picture <keep>/finds/request-pictures/e0fd7808c8cf245a9ca3bfb38bb7e9c2.webp.
- REQ-10, request 3925be6ecc236f9aabc01ba5dfaaca13, 2026-12-01 20:52, room Natural Entryway (14554): "another exit down broken, though probably just not finished"?"; picture <keep>/finds/request-pictures/3925be6ecc236f9aabc01ba5dfaaca13.webp.
- REQ-13, request e9451e932eb7d7e928cb48a6c2714c34, 2026-12-01 20:54, room At the Castle Wall (11426): "the exits up are not attached to the walls"; picture <keep>/finds/request-pictures/e9451e932eb7d7e928cb48a6c2714c34.webp.
- REQ-24, request 5c88f053f3fc4794da95432597304f9a, 2026-12-01 21:12, room Submerged Cavern (109292): "exit up is just this opening, no ladder, no rope, nothing"; picture <keep>/finds/request-pictures/5c88f053f3fc4794da95432597304f9a.webp.
- REQ-28, request 4ad587c2ed0017f777df79cb4b65fe29, 2026-12-01 21:19, room Deep in the Tangle (106813): "When coming from the south, i end up like this in almost the very west south corner of the room"; picture <keep>/finds/request-pictures/4ad587c2ed0017f777df79cb4b65fe29.webp.
- REQ-29, request c44b79f8b34377b1386d708d722aef56, 2026-12-01 21:19, room Hidden Courtyard (107213): "same issue here. when i come into the room, i end up in south west corner"; picture <keep>/finds/request-pictures/c44b79f8b34377b1386d708d722aef56.webp.
- REQ-30, request 0519b5c828b94f9ce95bf83ab9c8594e, 2026-12-01 21:20, room Hidden Courtyard (107213): "and when i leave the instance, from N or E i end up in north eastern corner"; picture <keep>/finds/request-pictures/0519b5c828b94f9ce95bf83ab9c8594e.webp.
- REQ-63, request bfd96b2fce2929586317050f92b83700, 2026-12-01 22:13, room Under the High Cliffs (7211): "exit down does not open up"; picture <keep>/finds/request-pictures/bfd96b2fce2929586317050f92b83700.webp.
- REQ-70, request dbdede51c5e55b3a5f5d7d8ae894a0fc, 2026-12-01 22:24, room Dark, Cramped Cavern (119261): "nice opening down ..."; picture <keep>/finds/request-pictures/dbdede51c5e55b3a5f5d7d8ae894a0fc.webp.
- REQ-74, request d09a279d1c0deb157eab54bb755dccbc, 2026-12-01 22:34, room Shadowy Lake (14640): "Exit down is not designated. At least an arrow down should be pointing here"; picture <keep>/finds/request-pictures/d09a279d1c0deb157eab54bb755dccbc.webp.
- REQ-82, request 1079f41023c977bc8387ff3fa70a82e1, 2026-12-01 22:48, room Pebbled Path (8536): "When doing such a long room, place the players in the same zone when they arrive. right now the players end up everywhere across the place"; picture <keep>/finds/request-pictures/1079f41023c977bc8387ff3fa70a82e1.webp.

## Covers (2026-12-02)

Open P1 fixes that are cases of this ticket (each carries `covered_by: "FIX.795"`); its proof checks each one's acceptance:

- FIX.725: stairs_smoke red on main: ways up in tunnels and caverns reach about 5, not a storey (105740, 105370, 100835)
- FIX.780: Cave way-down openings drawn as flat dark straight-edged rectangles on the floor (Troll Warrens hall 6860)

## The user's words (2026-12-02)

2026-12-02: "I only reported two, but the issue was general. All exits up and down were like that. And the bad things are - square form, unnatural. No connection between up and down. Cave probably needs just a dark opening, with some ornament, stones, rope hanging or ladder visibly going down and arrow down pointing towards it."

Planned as B2 (one drawer of a way's end: an irregular dark opening, a broken ring of stones, rope or ladder over the rim, a floor arrow at it; then the pair as one object with one outline), Fable's review <storage>/fable-1202-trunk-ways/REPORT.md B2; priced before it starts.

Slice step 5b (2026-12-03, fix/way-openings-795-ab on fix/way-openings-795): two fails from the ways trial (fix795-trial5), fixed at the source.
- WayRules.small_kind(finish, door): a way with a door takes the trapdoor with its leaf in any room. A natural hole has no leaf, so 7211 drew the same hole shut and open, and 651 drew a door frame of planks around a hole. 83 of the trial's 156 small-kind holes have a door.
- WayRules.HANGING: rope and rope_ladder hang from their opening (support "hang") and never stand free. 7316's rope was drawn as a 2.4 x 5 slope in the rope's material. A flight that stands free takes its own kind's material.
- Contracts: way_openings_smoke (a way with a door is never a leafless small kind); test_way_supports (no rope drawn as a flight, no flight in a rope's material). The second waits for the bake.
- The user, asked whether Caves should build the cave slopes after the rope holes land: "Yes". Slope step 0 (the dry run) is done (storage caves-ways/DRY-RUN.md); step 1 waits for the user's look at the pictures.
- The user: "It has to be overridable, right? Manual "just do a ladder" should be sufficient to manually and permanently place a ladder instead of the slope". Step 1's wish reads RoomWays.way_of(), including the hand kind.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (9f418fe199 2026-12-10 Way land feet read the drawn ground through one reader; stairwells kee); not re-verified by picture.
