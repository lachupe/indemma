---
status: current
checked: 2026-11-29
---
# Cave, wall and ground issues by root cause (sweep 2026-11-28)

Read-only sweep on main a4a522dfd (no code changed, no bake run). One block = one bake stage that makes the defect.
Written as the sweep goes; the block list may be refined lower down.

Sources: `tools/task_index.py list --status=open` (fix 257, mapedit 606, feature), ticket bodies, bake/ code.

## B1. Cave shell rock: torn, open or uncut where shell rooms meet ways and built rooms

**What the player sees:** inside a cave, black gaps where the rock wall stops in mid-air, the rock lid with a slit of void,
a way that runs into solid rock instead of an opening, flaps of rock standing over the rim, ground shards sticking up.

**Mechanism:** the shell bake `bake/cave_shell/field.py` (`openings()`, `opening_rows()`, `way_end()`, the stubs and links that
`bake/cave_shell/rooms.py:load()` builds from the edge table) carves the hollow and the cut ends; `bake/cave_shell/mesh.py` closes and
welds the walls/rim/cap. Where a way leaves the shell into a built room or another frame, the shell cuts its wall and trusts the
built room's kit to close the rest (`openings()`: "the room's kit walls go on from there"); where that built room draws no side
there either, the cut end looks into void (cut_end_gap). Hidden ways get a patch the game lays in (`secrets.py`); its edges do not
always meet the rock round it (open_edge "seams", way_uncut on secrets).

**Detector:** `tools/cave_shell_census.py` (ran read-only on a4a522dfd, 1 min 40 s): no_hollow 0, open_edge 200, in_built 3,
way_uncut 23 (of 5581 shell ways; 15 of the 23 are hidden/secret ways), cut_end_gap 78 (51 in Moria), rim_step 303 (Dunland 32,
Moria 30, Troll Warrens 15), stray_shard 499. Report-only bands in data/count_bands.json.

**Detector gap:** MAPEDIT.1261 (118902 Lofty Cavern, troll-caves, a shell room owner "rough": "opening or tearing in the cave lid")
is in NO census class. A lid hole seen from below is not measured: add a class "lid_hole" = sight lines straight up from the
walked area that meet no shell face (or a back face) under the room's CEILING_OVER..top, outside a declared open shaft.

**Tickets:**
- FIX.655 Smugglers' Burrow tear (landed s1128c; leftover counts above are map-wide, not 110035/110036, which are clean now).
- FIX.654 shell through built rooms (code landed via fix/shell-built-overlap; in_built 3 left, all Moria: 38017 Top of a Hidden
  Stair 34 triangles, 37366, 37400) - close after these 3.
- FIX.639 Chasm of Unqalome spiral (Dunland 60190-60844: rim_step tops the map, 60196 47 steps up to 4.7 high; open_edge 60818 7
  ends; way_uncut 60818->60820). Partly an open-shaft-by-design question: the chasm's rim must be counted against its void.
- FIX.646 13237 Cave in the Cliff: no opening in its shell wall to the river (stray_shard 4 there too).
- FIX.667 wall lamps of shell room 113517 hang off the rock (props laid on the kit plane, not on the shell's wall) - placement of
  props on shell walls, same stage's output read by props.
- FIX.426 / FIX.226 Great Hall 34276 rock seams/ shattered band between cornice and vault (shell meets a finished hall).
- MAPEDIT.1261 (118902 lid tear, NO DETECTOR CLASS), MAPEDIT.1252 (110040: cave terrain broken beside the north door),
  MAPEDIT.1218 (109770 Hewn Halls: cave tears at contact with the hewn hall; today 109770/109774 no census row: likely fixed by
  cut_end_gap work, needs a picture), MAPEDIT.1264 (118914 "openings everywhere in the walls": see B2, owner built).
- MAPEDIT.1201 (101112 A Secret Cave, shell natural: "no opening to the east"; the edge east is an open exit, yet the census
  gives the room no way_uncut row: a second detector gap, check the stub's end against what lies east) and MAPEDIT.1206 (110036
  Landing: "there is no tunnel to the south, south is the lake": the shell cuts a tunnel stub for a way whose far side is water).
- FEAT.212 cave shell (parent), FEAT.356 orc dressing on shell rock (dressing, not this block's work).

**Proof rooms:** 37914 Sloping Passage (Moria: open_edge 8 ends + 44 ground shards, worst room in two classes);
116613 Pool of Lava (Moria: cut_end_gap, 245 sight lines into void from the built room beside it); 60196 Start of the Chasm Trail
(rock top stepping 4.7 over its rim, 47 steps); 118902 Lofty Cavern (the user's lid tear, census silent).
**GOOD room (must be skipped):** 110036 Landing (FIX.655 fixed: roofed, no class) and 110035 Stream under an Overhang.

**One-rule fix:** the shell owns every cut it makes: at a way into a built room or out of the frame the shell closes its own
cut end round the opening (a jamb of rock back to the built room's side line) instead of relying on the neighbour's kit; a
hidden way's patch is cut from the same outline as the rock it sits in (one outline, no second patch edge). Merge way_uncut into
this stage's opening rule (advice already given): an opening is cut where the walking line crosses the wall, by construction.
**Bake:** yes (cave_shell.bin). **Risks:** Moria carries most counts (one big frame, slow bake); built rooms that today get
their kit wall on the cut side would get a double wall; open shafts (Chasm) must stay open - the jamb rule must read
`open_shafts()`.

## B2. Who draws a cave room: rock or a people's kit (owner rule), and the seam where the two meet

**What the player sees:** a room the words call a cave, burrow or tunnel drawn as a Mannish/dwarven room (straight stone walls,
windows underground, a plank door "with no wall round it" set in raw rock); ruined-kit walls inside a cave that show "openings
everywhere" into black void; cave-like INDOORS rooms as houses; underground lakes and streams as box rooms.

**Mechanism:** `bake/cave_shell/rooms.py:owner_of()` (called by `frame_rooms()`, read by the shell AND by `bake/frame_land.py
shelled()`) decides per room "natural/rough" (shell rock) or "built" (kit walls drawn by the sides/kit stage). Only `CAVE_NAME`
(cave/cavern/grotto) overrides a kit; "tunnel", "burrow", "passage", "pit", "den" do not (they are in `INDOOR_CAVE`, used only for
kitless INDOORS). A built room inside a shell place then gets kit walls; a *ruined* kit has gaps by design, and behind the gaps
there is no rock (the shell stops at the built room: FIX.654's rule), so the gaps look into void.

**Detector:** NO DETECTOR as a class. Measured now (read-only pass over every space frame's `frame_rooms()`): 282 rooms whose name
holds a cave/tunnel/passage/pit/burrow word are drawn "built" inside a place that has shell rooms: dwarven 148, dwarven_ruined 59,
mannish 36, dwarven_defiled 21, kitless 10 (mostly Dunland fall rooms, undrawn on purpose), orcish 3, ruined Mannish/elven 3.
A map-wide detector would count (a) built rooms with a RUINED kit whose wall gaps face no rock and no room (the "openings
everywhere" class: about 62 candidates) and (b) built rooms in a shell place whose words say cave/burrow and give no builder
(not "hewn/carved/dwarven/marble"), each listed with name and kit.

**Tickets:**
- FIX.656 cave-named rooms are rock (code landed 6a6026ea9, ADR 0136; leftover: the rule covers only cave/cavern/grotto names).
- FIX.482 217 cave-named INDOORS rooms drawn as houses (wave 6 took the small INDOORS caves, 923a382b2; recount before closing).
- FIX.626 underground lakes/streams as box rooms (water owner rule landed; 8438, 5114, 6785, 7729 still listed).
- FIX.641 built rooms beside cave 5114 (weathertop-2) as flat floating slabs; FIX.640 cave 8438 lit against a sky-blue background.
- FEAT.214 plain caves take variations from neighbouring culture; FEAT.176 underground halls as cave halls with pillars.
- MAPEDIT.1200 (116341 "says cave, has stone walls": fixed by FIX.656, needs its picture), MAPEDIT.1201 (101112 no opening east),
  MAPEDIT.1207 (110040 Smugglers' Burrow and east rooms "also a cave": owner built, kit mannish, "Burrow" not in CAVE_NAME),
  MAPEDIT.1252 (110040 door north with no wall round it: the built room's door set into the shell rock),
  MAPEDIT.1264 (118914 Low Roofed Tunnel, troll-caves, kit dwarven_ruined: "openings everywhere in the walls ... most likely a
  cavern"), MAPEDIT.1232 (16173 A Wide Cave "should be converted"), MAPEDIT.1286 (13421 hall-of-celebration: 1n no walls, wn has a
  roof but is a cave), MAPEDIT.1289 (13399 Hall of Celebration: windows in an underground hall), MAPEDIT.1247 (6169 A Storage
  Cellar: no walls, an opening with no door), MAPEDIT.1254 (15690 Hidden Camp: "again draws NO WALLS"; also wants an instance).
- MAPEDIT.1271 (119319 Narrow Crevasse, glacier-ice-cave: the rock should be ice walls) - the shell's tone (`bake/cave_shell/tone.py`)
  has no ice; listed here because it is the shell's material choice (see also B7).

**Proof rooms:** 118914 Low Roofed Tunnel (ruined dwarven walls in a cave, void through the gaps); 110040 Smugglers' Burrow
(Mannish room in a burrow, door north in bare rock); 13399 Hall of Celebration (windows underground); 116341 A Secret Cave (before/after
of the landed name rule). **GOOD room:** a real dwarven hall with its kit, e.g. 34294 A Marble Tunnel (Moria, dwarven_ruined but
"marble" = hewn by dwarves) must keep its kit; the detector must skip builder-worded rooms.

**One-rule fix:** one words-first owner rule (FEAT.274's order): the room's own name and words decide rock vs kit; a builder word
(hewn, carved, marble, dwarven, built, cellar) keeps the kit; otherwise any cave word (cave, burrow, tunnel, den, lair, hole, pit,
crevice, grotto) makes it shell rock with the kit as a finish. And: a built room inside a shell place never shows void through its
gaps or door - the shell closes behind a ruined kit's gaps and frames a built room's door in rock (shared with B1's jamb rule).
**Bake:** yes (cave shell + sides). **Risks:** Moria and the dwarf halls are full of "tunnel/passage" rooms that are rightly
dwarven; a too-wide word list turns halls into rough rock. Fable/user call on "Passage"/"Tunnel" without builder words.

## B3. Cave mouths and way-in models on the open land: where the bake seats them and how big they are

**What the player sees:** a cave entrance set high up a wall with nothing in the room behind it (113001), an arch too big and too high
whose sill floats over or sinks into the slope (14565), a mouth that does not touch the cliff (16026), a slab lying across a way that
should be free (118877), a lone mound on flat grass, the Moria-gate stone used for every rock-wall way in, a rock plinth hanging under
a way-in piece, a mouth in the river instead of cut into the bank's cliff (12721).

**Mechanism:** `bake/mouth_land.py` (`mouths_of()`, `lay()`, `pocket()`, `terrace()`, `seats_to_try()` in mouth_choice.py) picks the seat
and cuts the pocket; `bake/mouth_relief.py` refuses a raise on flat land (`ALONE`, the game then draws the small closed rock,
`CaveMouth.stands_unlaid()`); `bake/mouth_frames.py` / `mouth_choice.py` pick the frame model; the game's `ModelFooting.seat()` adds the
plinth where the land was never levelled (FIX.538). The model size is the frame's own (e.g. 5.0 x 2.4 bare, 4.4 top for arches) and is
not fitted to the room's floor, its wall height or the face it sits in.

**Detector:** `tools/entrance_report.py --census data/world` (read-only, on a4a522dfd): stands proud 7 (107795 E, 110373 N, 12977 W,
14033 E proud 3.7, 16611 E, 17694 N, 98938 S), raised alone 5 (11152 S 5.1, 116709 S, 12361 N, 12504 E, 7972 N 8.5 high), small closed
rock on land 106 (79 "raised alone on flat land" incl. 6179 S = MAPEDIT.1205; 12 "would tear the land": 111792 S, 113099 N, 114131 W,
115363 E, 118212 N, 119025 W, 120319 E, 12836 S, 5717 N, 8301 N, 8464 E, 96294 N; 14 "a walk across"), set-in: sides open 2, back not
in rock 1 (14033 E, 107795 E).
**Detector gap:** 14565 E (MAPEDIT.1284: "too high and too big, its lower border does not fit") and 118877 E (MAPEDIT.1258 slab) read
clean ("bare 5.0 x 2.4, top 1.2 behind 1.8"). Not measured: the sill's height against the room's own floor at the door, the opening's
size against the room's walls/face, and models chosen by stand-in that are not cave mouths (113001's Moria stone is a portal model,
not in this census; 16026 neither). A map-wide detector: for every way-in model (cave mouth, portal, gem front) measure sill minus the
room floor at the side (flag > 0.5 or < -0.5), opening height over the face height behind (flag > 1), and the same model id used on
more than N unrelated ways (the "Moria stone everywhere" class).

**Tickets:** FIX.548 (landed today; its leftovers are the census rows above), FIX.555 (hand-placed mouth: pocket laid at the side's
middle), FIX.538 (remove the game's rock plinth; the bake seats every piece), FIX.526 (Moria-gate stone as every rock way-in, set high
at 113001), FIX.517 (orange mouths), FIX.381 (no bake recess/frame where an openings model stands), FIX.595 (verifier: three portals
with no model, tent floats 1.0, a cave front's empty frame, humps with no pocket), FIX.645 (mouth seat cut into the bank cliff,
12721), FIX.205 (caves on steep land under the surface), FIX.648 (Entranceway portal floats 1.1), FIX.647 (stairwell head in the Green
River), FIX.483 (grey slab door as way-in), FIX.492 (secret rock heap does not hide, 15257), FIX.568/FIX.570 (white boulder rings,
Redhorn), FIX.432 (5532 exit is only some rock), FEAT.224, FEAT.305 (hill for hillside caves), FEAT.168 (portal look on a rock face).
MAPEDIT.1205 (6179 "room for a normal hill with a proper entrance south": census "raised alone"), MAPEDIT.1231 (16026 entrance does
not touch the wall), MAPEDIT.1240/1241 (113001: standing in the boulder; entrance west very high up the wall), MAPEDIT.1246 (104782
wrong cave model, the one with two openings wanted), MAPEDIT.1258 (118877 slab east), MAPEDIT.1284 (14565 too high, too big),
MAPEDIT.1216 (119701 Before a Great Portal: the huge black portal is missing), MAPEDIT.1255 (15922: miniature house on a green pad,
too small - see B8).

**Proof rooms:** 113001 Rocky Deadend W (Moria stone high on the wall, nothing behind); 14565 Small Hills E (arch too big, sill off
the floor, census silent); 14033 E (dwarven tunnel portal standing 3.7 proud of the land behind, sides open); 7972 N (mound raised 8.5).
**GOOD room:** 118575 S (natural rock arch set into rock 9.7 behind, set-in classes none; a FIX.548 case, confirm in its picture).

**One-rule fix:** the mouth stage fits the model to the place, not the place to the model: the seat's sill is the room's floor at the
side (one height, read from the final land), the opening's size is clamped to the face it is cut into (never taller than the face,
never wider than the side), and a mouth that cannot be laid that way is laid as the small closed rock flush with the room, never
raised high. Portal/stand-in way-in models go through the same seat function (one seat API, the game's plinth code deleted).
**Bake:** yes (mouth seats + land). **Risks:** FIX.548 just reworked this pipeline; the land stage order (B6) decides the final
heights, so the seat must read the final land (bake order: entrances after terrain and water).

## B4. Open-land sides with no exit that look walkable (world grid)

**What the player sees:** on the open land a side with no exit has only a low bank, scree, tufts or a few boulders with gaps, or a
gentle slope: it reads as a path ("no exit south, looks sloppy and easily walkable", "exits N W S are not blocked", "west is a lake").

**Mechanism:** `bake/side_pieces.py` lays the side pieces from `bake/side_compose.py`/`side_land.py`/`side_scree.py`/`side_stones.py`;
`bake/side_census.py` (`closing()`, `barrier()`) judges a side closed by the HEIGHT of soft heaps (mounds, scree, tufts) and the
land's own steep face; the player walks over them. `bake/side_open.py:no_exit()` + `stated_open()` decide which closed sides may
be drawn open. The rule "exits decide passage, readings the view" is met on paper (height) but not in what reads as a barrier.

**Detector:** `tools/doors_census.py` (read-only, a4a522dfd): d_open_no_exit 6 (105483 W, 2339 N, 2746 E, 7793 S; open_sides
ratchet), d_soft_closed 4188 (closed world sides held only by soft heaps; an upper bound: a steep land face counts too).
c_exit_closed 1 (5801 S), e_way_in_bare 13 (797 N, 1966 E, 8162 W, 8180 E).
**Gap:** d_soft_closed mixes real cliffs with walkable heaps; split it by the land's own step across the side (a face over
FACE_STEP closes; heaps alone do not) so the count measures what the user walks over.

**Tickets:** FIX.375 (sides without an exit look open: Greenway hills, Greyflood fields; MAPEDIT.345, 349, 369, 382, 403), FIX.314
(Valley Side's closed south line disappears from the camera), FIX.597 (verifier: towns' open sides, faces laid alone, no wall courses),
FIX.546 (green banks as default separators), FIX.301 (rock beside an obvious natural fall), FIX.615 (5245 S level step + cut face
instead of the walkable scree: the opposite case, an exit drawn closed), FIX.564 (hand open_water side draws boulders and land),
FEAT.67 (borders), FEAT.155 (no closed side over a through-way). MAPEDIT.407, 411, 641, 677, 690, 745, 750, 751, 985, 1104 (the
fix/walls-2 group, still open), MAPEDIT.1208 (6600 Dark Ravine: west should be blocked, the ravine missing), MAPEDIT.1278 (14640
Shadowy Lake: no exit west, it is a lake), MAPEDIT.1226-1228 (7211/7205/7203: "HIGH cliffs, where?", plateau, steep rocky slope:
the words' relief not drawn, see B6/FIX.499).

**Proof rooms:** MAPEDIT.690's and 750's rooms (south/N W S "not an exit", walkable); 7793 S and 2746 E (d_open_no_exit rows);
14640 W (lake side drawn as land). **GOOD room:** a closed side backed by a cliff face (any d_soft_closed row whose land steps over
FACE_STEP), e.g. 5245's neighbours on the scree that ARE closed.
**One-rule fix:** a no-exit side on open land is closed by something the walker cannot cross at the play camera: a continuous
hard course (hedge, wall, fence, rock run) or a land step of at least the face height; heaps and scree are dressing, never the
closure. Water beyond a no-exit side draws its shore, not land. **Bake:** yes (sides). **Risks:** the user also dislikes rock rings
(FIX.568 white boulder rings) and kit walls in the open world (ADR: no kit walls outside); the closure must come from the land
(a step/bank) or natural courses, not stone walls.

## B5. Closed sides inside towns, houses and other local spaces drawn as nothing (missing walls, missing ground)

**What the player sees:** a room's side with no exit stands open into dark void, sometimes with the floor ending in a diagonal edge
(117079 Prancing Pony east: "No wall, ground missing"); a cellar with no walls (6169); a camp with no walls (15690, "again draws NO
WALLS"); a town street open where it has no exit; an archway standing with no wall either side (MAPEDIT.1242); a DOOR exit drawn as plain
wall (11601 N, FIX.434); a side that is just transparent (FIX.438).

**Mechanism:** the edge table (`data/world/edges.json.gz`, edge bake) marks such sides `kind: closed` and gives a `kit_a` record
(117079 E: closed, timber, built); the game's side drawer (SideDraw / the room kit) builds the wall from it, but the room is drawn at
its display place in another frame (117079 authored in space:the-prancing-pony at x 243.1, displayed in space:bree at 244), so the
wall and the floor are laid for one rectangle and the neighbours for the other. Sides with `kind: closed` and NO kit record and no
shell rock (15690 W/E: closed, no kit) have no drawer at all.

**Detector:** NO DETECTOR for local spaces (doors_census and side_census cover world sides only). Measured now: closed sides in space
frames with no kit record: 2101 (INDOORS 355, CITY 101, FOREST 490, FIELD 409, MOUNTAINS 206, HILLS 156, ROAD 105, water kinds
221); 42 of them belong to shell rooms (rock draws them). A map-wide detector: for every room of every frame and every side with no
exit, ask "what closes it": a kit wall, a side piece, shell rock, frame land rising over FACE_STEP, or a neighbour room's floor
flush with it; count sides with none, and rooms whose drawn floor rectangle differs from the rectangle their sides are laid on.
This is the detector the fix/walls-2 group never had.

**Tickets:** FIX.765 (map-tier reds 2026-12-01: town lids and open sides, side_one_drawer 117986, a-lonely-hill footprint, hall crown, Fornost gate, great gates terrace), FIX.530 (towns stand open: a street side with no exit has no wall, an archway with no wall; the 299 "unstated" world
sides were fixed, the local spaces were not counted), FIX.565 (empty cells inside a town space drawn as closed box houses), FIX.669
(town_sides_smoke: lids missing at 11905, 1983, 2044, 1389), FIX.535 (walls in two layers: building walls and one city ring),
FIX.534, FIX.206 (Cobble Street wall facing the vacated cell), FIX.434 (11601 door exit drawn as wall), FIX.438 (11932 N transparent),
FIX.439 (11814 ruined walls too low), FIX.408 (shack sides as hedge and fence), FIX.389 (hand 'none' on a door side turned back to
stone), FIX.212 (Caras Galadhon's earth wall), FIX.545 (Grey Havens city wall only on land sides), FIX.420 (Rocky Crag city room with
no wall facts draws a flat plate), FIX.442 (instances vacate cells: emptied sides; likely fixed 3654e2ccf, re-check), FIX.565.
MAPEDIT.1250 (117079 east no wall, ground missing), MAPEDIT.1254 (15690 no walls), MAPEDIT.1247 (6169 cellar no walls, a north opening
with no door), MAPEDIT.1242 (3857 exit north only an arch, no walls), MAPEDIT.1286 (13421 1n has no walls), MAPEDIT.1201 (101112 no
opening east - the opposite: a way with no opening, see B1/B2).

**Proof rooms:** 117079 Prancing Pony Inn E (closed timber side, nothing drawn, the floor cut short; authored vs displayed frame);
15690 Hidden Camp W/E (closed, no kit, nothing draws them); 6169 A Storage Cellar (four closed timber sides, user sees no walls).
**GOOD room:** 117080 (the Pony's room north; its sides are walled in the same picture) - the detector must find its sides closed.
**One-rule fix:** every side of every drawn room is answered once by the bake: exit -> its way; no exit -> one closer chosen from
the room's own kind (kit wall, shell rock, frame land step, hedge/fence course), written into the side record, and laid on the
same rectangle the floor uses (the display rectangle). The game draws only what the record says; a side with no closer is a bake
error, not an empty draw. **Bake:** yes (edges + sides). **Risks:** the relocated/display-frame rooms (Bree's Pony, the ruins
miniatures) - the rectangle rule touches the found layout; open-air local spaces (pastures, forests in instances) must close by land,
not walls.

**Steps 3-4 (caves/b5-walls-at-floor, caves/b5-shared-walls; 2026-11-30):** one rule for the floor a side's wall stands at, `bake/side_stand.py`:
rooms of a side agreeing within FLOOR_AGREE (0.3) stand at their floor; a wall shared by floors FACE_STEP (3.0, `bake/shape_checks.py`) or
more apart is the HIGHER room's, laid at its floor (the lower room's side is closed by the face); under FACE_STEP each room has a course of its own at its
own floor (a kit wall within STRETCH_MOST is one wall reaching both floors, as before). Read by `side_small.lay()` (a small room: one course per floor),
`side_pieces.run()` (a full room's course: `Stood` ground, a second pass for the second course; ways, water sides and natural courses over a step
under FACE_STEP keep the land; in a frame a room's own wall stands on its own floor) and `side_kits.tiers()` (a kit wall of two rooms). The old
"floors disagree: the land at the line" fallback is gone. Not solved here: 113239 south (a one-way far-jump edge keyed on 113238's line, a geometry
fault of the edge key, not a height) and 102813 north in space:angmar (the stage's frame ground reads 102813 at 4.6, its table row says 0.0).

**Step 5 (caves/b5-close-all; 2026-11-30, "fix once"):** the census's closed_no_closer on the step-4 bake: 49 sides (the band's base read truer, 50), now 3. Census
answers (a side that is open or closed by another drawer on purpose, read by the stage's own functions): `stated_open` (13: a quay, a ferry's or a ship's deck,
the Valinor quay: the table's `open_by`), `bridge` (1: the deck's parapet), `mouth` (3: a laid mouth's footprint on the line, side_small.under_mouth()),
`water` (2: the frame land's water covers 1665/1666 north). Bake rules: a twin's wall at another floor than the room's (more than FLOOR_AGREE under) is not
the room's (side_small.below(), was half a storey: 13 sides, small rooms 1-2 under their twin); a ONE room's wall whose floor stands HIGH_OVER (FACE_STEP)
or more over the land at its line stands on its floor (side_stand.high_over(): the tower 17767..17770 and 14411, kit walls too, side_stand.lifted()); the
landing face of a one-way far jump of a Portal's way in is a closed side of its own room (side_portals.far_jump(): 113239 south, FIX.726). The entrance
report no longer calls a door bare that the stage laid a gap or a model on (FIX.727: 17396 east, 9083 north). Left, a design choice (FEAT.271 step 5, kit
walls are removed in the open world): 21368 west/east and 93651 south, rooms of buildings with no model (110560 south is partly closed, the same kind).

**State 2026-11-29 (paused for the usage limit), caves/b3-seats-2b:** landed d93b03e3b (s1129j): seat census, bare openings at the floor
(seat_sill 35 -> 6). On the branch, not landed: rock doors slide to a free spot at the floor (113001 W, 14967 E laid; the game's cliff search
gone); the bake picks and seats the ~141 look-way models (same pick; unseatable ones keep the game path, `entrance_unseated`); bare openings in
one rounded mound (no wedges/box); shut leaves cover their whole opening, root curtains to the floor; hobbit holes/homes get no picked piece;
house/hut/chapel fronts with a picked piece are seated at the model's own size (shifts ~46 existing front rows: check with the houses owner).
Dry run on c2de7054e (s1129k snapshot): ground unchanged; sill 7 (110394 E new: front 3.3 under), under 14, door 7. Next: dry run on the head,
the map smokes with MUME_WORLD_FINE on it (portal_icons 3 hobbit holes, entrances 113777 N), the laptop's trial-b3-2b pictures (14565 E,
118877 E, 10139 S, 102856 N, 103098 E, 110394 E), gate, PLEASE LAND. Then step 2c: the game's rock plinth deleted.

## B6. Miniature walls: the miniature's own sides against the land's sides

**What the player sees:** a miniature (a small walled farm, camp, house or street on the land) whose doorway has no wall course
round it (a gap 2+ units wide beside the door), fences and walls of the land standing inside the miniature's own yard (Hobbiton's road),
a closing piece across a way in, the miniature standing a bit off the land, "the miniature has no walls", a house too small for its pad.

**Mechanism:** `bake/side_miniature.py` (`own_side()` lays a miniature room's sides at its own scale via `bake/side_small.py`;
`held_keys()` holds back land sides whose line runs along/inside the footprint; `on_footprint()` is the shared test), read by
`bake/side_compose.py compose()` and `bake/side_pieces.run()`. Two systems lay a wall on one line: the land's side pass (full size,
cell lines) and the miniature's own (room scale, realised rects); where `held_keys()` misses (a line half on the footprint) both or
neither stand. Door courses: the small side lays its wall course with the door's gap from the full-size door width, not the
miniature's scale (FIX.663 fixed one case, 1616).

**Detector:** `tools/place_walls_census.py --miniatures` (read-only now, 491 miniatures): land_sides 7 (all Hobbiton: road-to-the-hill
2427, 2428, 2432; a-mill-yard 2427; east-road 2422), door_bare_side 77 (23 unnamed: Moria 8 incl. 111037/34061, Bree 7: 117094,
117095, 117630, 117686, 117717, 120214, 120219; dunlending-hut 13228, 13235, 13236; savage-garden 116454, 116455, 66719), closed_across_way
77 (1 unnamed; 28 'twin', 17 'secret' held), plate_no_room 0. Bands in data/count_bands.json (report only).
**B6 step 2 (2026-11-30), measured on today's world:** the unnamed door_bare_side are not one door-gap cause. The census (`apart`, named, still
counted: 72 -> 72, unnamed 23 -> 10) shows 13 of them are ways between rooms placed apart in the layout (a cell or more off the line, or no stretch
along it: Moria 111037/38135/96765/111038/37255, Savage Garden 116454/116455/66719, Bree 117717, Emyn 112398, Maggot's Farm 3146, Trail 115477, 14425):
`side_portals.long_lone()` splits a way into its faces only where exactly ONE face has kit facts (`bool(kit_a) == bool(kit_b)` is true whenever both
dicts exist), so the pair's key lays wall and doorway on one face's line and the other room's own face has none. Splitting every unshared same-frame
way (143, 14 already) is a design choice with a wide effect (129 ways), held for the coordinator. 10 stay unnamed: small-scale rooms with a sparse
bush course or a wide room across (2475, 14142/3, 110562, 37323, 96685, 2433, 3176 south, 16350, 2463).
**B6 step 2b (2026-11-30):** `long_lone()` now splits by geometry alone (the faces do not share a line), not by kit facts: each face of a way between rooms placed apart is laid on its own room's side. Dry run (side stage on a copy of data/world, census --miniatures): door_bare_side 70 -> 56, `apart` 13 -> 3 (left: Bree 117717 south, 14425 west, 7793 west), closed_across_way 83 -> 81, overlap_sides 9 and side_no_course 70 unchanged. Needs a bake to land.
**B6 measured 2026-12-01 (main 91e51f7a3, census --miniatures, no bake):** land_sides 0 (band 7), overlap_sides 9 (Hobbiton
road 6, a-mill-yard, east-road, shepherdess-home 619), door_bare_side 75 (28 unnamed, band 23: Bree 8, Field of Pipe-weed 8,
Moria 5, dunlending-hut 3, log-jam 3, shallow-gulf 3), closed_across_way 94 (16 unnamed, band 1: a-space-in-rohan-1 14,
intertwined-paths 11, Bree 6, Lorien 6, fields-of-combe 4, rivendell-2 4), side_no_course 65 (0 unnamed), plate_no_room 0.
The two unnamed rises (door_bare_side 23 to 28, closed_across_way 1 to 16) are new since step 2b: next to read.
**Read 2026-12-01 (side stage dry runs on a copy of main's world at 34ed55296 and 97ecd14b6, census --miniatures; storage/tmp/b6-rise):**
closed_across_way 1 -> 16 is B5 step 5's one-way far jump (97ecd14b6, bake/side_portals.far_jump()): the landing face of a one-way
way is its room's own closed side, so the forest mazes (intertwined-paths 98507/98508/98509/98536/98544, entangled-bushes 119891/
119914, dense-forest 17534, barren-hillocks 116022) lay thicket, rock or log across the arriving way, where the room has no exit:
the game's own. The census names it `landing` (tools/place_walls_census.py landing_face()): unnamed 16 -> 1, the band. Not the
twin floor rule nor the high-over stand (both tried reverted: 16 each). door_bare_side 23 -> 28 is not from the side code (the
side stage before step 5 gives the same rows on today's world): the world's inputs changed (layout or edges, 11-30 12:54 to
16:50). Of the 28: 13 are gaps of 0.5-0.7 units in small rooms (Field of Pipe-weed 117865-118160, kitchens 9759/110540/110541/
117321, Green Dragon 2482, broken-hilltop 113198/113201, the Fornost waystation 116655) at the census's GAP x scale edge; the
wide ones are older (white-square 2463 10.7, road-to-the-hill 2433 5.0, a-mill-yard 2475 4.9, Dunland 14142/14143, 110562,
96685, 16350, Rushey 3176) and Moria 38017/38018/96000 1.5-1.8. Next: read one 0.5 gap (117867) at its scale before any rule.
Advice kept: split land_sides (the land pass laying on a miniature: a held_keys() fault) from the opening classes (door_bare_side,
closed_across_way: the small side's door course) - they are two mechanisms.
**Gap:** "the miniature has no walls" (MAPEDIT.840, 1150 hidden cellar, 765 "ALL rooms are missing the outer walls except the gate")
is not counted: a miniature room's closed side with no course at all (as B5's detector, at miniature scale). Off-land height is
held by tests/miniature_census_smoke.gd (FIX.366: 5 spaces over 0.25).

**Tickets:** FIX.663 (remainders after batch D4b: Rushey 3176 kit wall across a portal way, secret-faced; back to fixing),
FIX.366 (five miniature spaces off the land), FIX.603 (palisade runs squeezed beside a gate), FEAT.360/FEAT.361 (detectors), FEAT.216
(seated not fenced), FEAT.118/FEAT.130 (miniatures as bake rooms), FIX.653 (plate_no_room, 0 now). MAPEDIT.636, 764, 765, 840, 901,
946, 969, 973, 989, 1150, 1255 (15922: miniature house on a green pad, too small: the pad is FIX.668's class, landed 8d5612618; the
scale is FEAT.297's), MAPEDIT.753/911/915/922/954 (city walls through buildings, gaps, hanging in the air: city-ring walls, close to B5).
**Owned elsewhere (Cities Icons session, Fornost becomes an instance):** MAPEDIT.1107 (western Fornost ruins miniature
space:a-space-in-fornost-1, "West of the Wooden Gate", cells near 216,-27/-28, becomes an instance), FIX.370 (closes with it),
MAPEDIT.615 and FIX.666 (lose their miniature drawing). No proof rooms are taken from western Fornost.

**Proof rooms:** 2427/2428 road-to-the-hill (Hobbiton: land fences inside the miniature's footprint); 117094 / 117630 Bree (doorway with
a bare gap in the wall course); 13228 dunlending-hut (door bare). **GOOD room:** 1616 Grey Havens west (FIX.663's fixed case: the open
front at the full door width) - must stay clean.
**One-rule fix:** one owner per line: a line that touches a miniature's footprint at all belongs to the miniature's own side pass
(at its scale, with its door gap scaled from the room), the land pass lays nothing there; and a miniature room's closed side with
no course is an error (B5's rule at miniature scale). **Bake:** yes (sides). **Risks:** Bree and the Hobbiton road are much looked at;
twin/secret holds must keep their reasons.

## B7. Ground tearing, peaks and broken steps on the land (the planes solve)

**What the player sees:** a spike or ridge of land rising out of a side or a room's flat middle, an "Everest climb" over a plain
exit, a level step with a cut face where the words say a walkable scree slope, a hollow pit, the land standing over a room's floor in
one corner, a model or house standing on "broken terrain".

**Mechanism:** the planes/land solve: `bake/planes_region.py` (`stand_areas_step` keeps a room's flat core and gives the rest of the
cell up on a side with a face; the freed points then follow the prior relief in `membrane_step`, r = h - B, and rise where no target
holds them: FIX.607's reading), `bake/story.py`, `bake/landform_field.py` (hills, humps), `bake/planes_faces.py`, `bake/abrupt_face.py`
(closed sides between different land become abrupt faces). Order-dependence (FIX.365: Python hash seed) and late passes losing a
notch (FIX.533) are the same stage. Hand statements (HS.708-716, NC.2) patch three faults instead of fixing them (FIX.618).

**Detector:** `tools/ground_spikes.py data/world` (read-only, 1 s, a4a522dfd): sides 124 (501 points; 101 of them on a JOINED way =
a peak across a walkable exit; bands >16: 2, >8: 11, >4: 69), cells 130 (2 inside a stand area), stand 45 (33 by a canyon), set_in 4
(hand set_in not met: HS.118 at 7893 S wants 6.0 got -3.7). Not yet a ratchet in bake/verify.py (FIX.618's step).
**Gap:** "ground breaking/flaking" at seams between two plates or between land and a room floor (cracks, slivers, a floor ending in
a diagonal edge) is not counted by ground_spikes (it looks for heights, not holes). A map-wide detector: on the final height grid and
the room plates, count points inside any room's walked rectangle where the drawn ground is missing (no plate, no land within
FLOOR_UNDER) or two drawn grounds differ by more than a step without a face record.

**Tickets:** FIX.763 (map-tier reds 2026-12-01: boulders sunk on slopes, mobs off the ground, Redhorn steps, a terrain mask cell, a forest band cell), FIX.618 (A9 planes faults, 21 tickets; owner paths story.py, planes_region.py, landform_field.py), FIX.607 (prior relief
rises inside a room's own cell, 38005), FIX.615 (5245 S cut face instead of scree), FIX.596 (ground and heights disagree: 26 rooms'
room_ground() vs resolve(), 15 off the grid, piers, Redhorn road steps 9.8-14.4), FIX.533 (ledges' notch lost to later passes), FIX.365
(hash-seed dependence), FIX.362 (hollows by water filled to the surface), FIX.442 (vacated cells leave hollows; likely fixed 3654e2ccf),
FIX.96 (Grey Mountains spike), FIX.121 (tall falls as flat tables), FIX.371 (long climb as spiky cliff), FIX.373 (quick bake plates no
rim), FIX.499 (a cliff/hill the words name not drawn), FIX.376 (hill-named rooms on flat land), FIX.619 (fall rooms are air), FEAT.226,
FEAT.74, R.2 (straight seams of the footprint blend). MAPEDIT.959 (mountain spike covers exit north), 1011 (west takes an Everest
climb), 720 (bump), 833 (earth spikes under the causeway), 1141, 1186, 1190, 1202 (5993 room should be lower, on the ground), 1229,
1226-1228 (cliffs in words, not drawn), 1239 (landed with FIX.668: house on broken terrain), 903 (icon breaks terrain).

**Proof rooms:** 8171 S (peak 18.6 over both floors across a joined way, 8 points); 105693 E (13.6 over a 2.95 floor, joined);
3291 (stand area: land 9.9 over the floor inside a room on all four sides F); 38005 Zirakzigil (FIX.607 corner). **GOOD room:** a
canyon room counted in `stand_canyon` whose walls rightly stand over the floor, e.g. 2167 (canyon sw) - the detector must keep
canyon walls apart from peaks (it already reports them as stand_canyon).
**One-rule fix:** inside a room's stand area and across every joined side the land is held to the floors (a hard target, never a
free point of the membrane); only a face record (a cliff, a hill the words name, a canyon) may lift it there. Then make ground_spikes'
`sides.joined` and `stand` (non-canyon) a verify ratchet to 0 and delete HS.708-716. **Bake:** yes (whole land). **Risks:** every
land change rebakes the world; hills and canyons (FEAT.226/227) depend on the freed points; one combined bake (water first).

**State 2026-11-29 (caves track, branch fix/b7-planes-hold), step 1 handed over:**
- Detector fixed: the `sides` census paired the map's 8-point cells, so rooms of a drawn layout (3 points a side) got the wrong
  partner and the land beyond it. 8171 S and 105693 E were detector faults, not peaks: 8171's south exit goes to 8172 (no land between),
  105693's reading lay past 105598. Now each exit on the level (edges.json) within two cells is walked core to core
  (bake/ground_census.py, the CLI tools/ground_spikes.py). New census `seams`: cuts of the land and hollows over 1.2 inside a core.
  Cores are read on their plate's plane (a tilted plate's corner is no hollow: 491 rows on the flat floor, 49 on the plane).
- Two mechanisms of walk peaks found on the planes tiles (replays, tools/planes_tile_replay.py): (1) a compass exit over an empty
  cell gets no corridor (bake/surface_corridors.py walked_pairs() pairs touching rects only), so the land between is free and a side
  fact's strip easing past the room's corner stands on it (7892 E: 7892's N/S "climbs 9.6" strips, ridge 105 between floors 91 and 84);
  (2) a corridor running a curved line leaves the rows both cores share free, and the free points follow the prior's slope (8443 E: 57
  in the doorway beside 8442's core, floors 39 and 35). One rule for both, bake/doorways.py: the doorway between two joined cores,
  across the rows they share (at least 3 points), is held hard at the grade from one floor to the other (held_points_step()).
- Dry run (planes stage over all 62 tiles on s1128n's write snapshot, main vs branch): walk peaks 38 -> 11, stand (no canyon) 12 -> 12,
  seams 106 -> 101 (15 new cut rows, 20 gone: churn of the cut class), cells 127 -> 123, set_in 6 -> 7 (HS.118 7893 W: the hand asks
  the land west to rise 6 where the exit to 7892 walks up 6.7; exits decide). 20 rooms' floors moved (most 2.33, 7731 beside the new
  7730/7731 doorway), 67 cores by over 0.25.
- Verify: counting rows ground_walk_peaks 11, ground_stand 12, ground_seams 101 (data/count_bands.json, fail 2 over: the dry run reads
  2 fewer than the bake), bake/verify.py verify_ground().
- HS.708-715 were already dropped on 2026-11-22 (FIX.618 (a)); HS.716 (38005 at 190) is a plane-tilt fault the doorway does not touch
  and stays.
**Step 2 (branch fix/b7-step2, 2026-11-29):**
- 3291 was no banks fault: straight_faces.wander_off() (tools/planes_join.py) nudges a natural face on a cell line one point into one of
  the two cells, and held only the massifs' cores; 3291's core fills its cell, so its rock stood a point inside, 9.6 over the floor. Now
  every room's stand area and every doorway (bake/doorways.py map_mask(): the same pairs over the map) is held there: faces wander
  outward only. The doorway hold mattered too: 5730 E, a face on the cell line south of the doorway nudged into it, 10.7 over 5.7.
- No cut through a floor: bake/floor_cuts.py clears every cut edge between two points of one room's core after the join, before the
  contract and face kinds (16428: nine cut edges along its core's rim, the land continuous across them). 248 edges in 92 cores.
- Cores offset on both axes (2902 W, 113966 E) hold their straight walk (doorways.line_hold(), a point either side, at the grade).
- The census reads the walk the bake holds (ground_census.walk_of(): the doorway box, else the line): one rule for stage and verify.
- HS.118 south/west and HS.688 west retired (walked exits; the coordinator, exits decide passage); the set_in census skips walked sides.
- Dry run, same snapshot, main / step 1 / step 2: walk peaks 44 / 5 / 2, stand (no canyon) 12 / 12 / 9, seams 106 / 101 / 42 (cut rows
  65 / 60 / 0; hollow rows 47 / 46 / 42), set_in 4 / 4 / 4 (the retired sides), cells 127 / 123 / 123. Step 2 against step 1: 198 points
  moved over 3, 18 floors over 0.05 (7731 +2.33, back toward main's). Ceilings: ground_walk_peaks 2, ground_stand 9, ground_seams 42.
**Step 3 (branch fix/b7-step3, started 2026-11-29; state for the next session):**
- 8549's hollow (9.3) is the laptop's Crack valley class (squeezed 8546 cell, crest crevices on a 3-point core tilted 0.34): its branch
  mapedit/crack-valley-1128 (hand floors HS.776-778, not_crest) owns it; heights_hand merges with step 2 through tools/hand_merge.py.
- Census corrected: `seams` `under` counts dry core points only (bake/ground_census.py read_wet(): under the water's sheet a point is a
  stream's or pond's bed: 17 of the 42 rows). A plate's drawn rim (1-3 units) is no limit: the floor outside it is the land itself.
  Now main / step 1 / step 2: seams 95 / 89 / 25 (all 25 dry hollows; 24 of them a single point on a core's rim, most on tilted plates
  0.15-0.48: 16370, 16437 8.1, 121446 5.7, 110381 5.0; 16350 the one inner, 7 points 2.8, HS.38's set-in room). Ceiling ground_seams 25.
- Where they come from (substage census on s1128n's release snapshots): the tiles leave most; planes.beds (+10: the join's steps and
  sheet beds lowered under the water), banks (+4) and mouths (+2) add some. Next: replay one rim hollow's tile (16437 or 121446,
  tools/planes_tile_replay.py) and see whether the tile's held core value (surface_plates.plate_plane() of the blob plate) differs from
  the plane the census reads at the core's corner, or a later pass lowers it; one rule then (every core point held at its plane by every
  pass after the tiles, as wander_off now does).
- Found (tile replays, tools/planes_tile_replay.py, and a dry run of the head, same snapshot):
  (1) a core point another room's plate had rastered stayed that room's (bake/surface_window.py raster_plates() first, the cores laid
  over only on free points): 16350 W held at the Great Gates' terrace (17903's rect cover), not HS.38. Rule, bake/core_claims.py: a
  point of a room's core box is its room's against every claim but another core box and a bridge's deck (stand_areas_step()).
  (2) a RANDOM or SPECIAL exit has no fixed partner (112463's random north is 106051, south-east of it): no walk on the land, in the
  doorways (bake/doorways.py NO_WALK, planes_step() `random`) and the census (level_exits() skips one_way_kind random-or-special).
  (3) NOT fixed, a design call: 17 of the 23 hollows (11 crest members: 16437, 121446, 110381, 16370, 8549 ...; 6 canyon members) and
  the 2 non-canyon stand rows (98041, 6964: canyon rims) are canyon_planes._take()'s narrowing: a crest's or a canyon's member gives up
  its stand outside the strip on its walled sides (owner -1; 16437's SW corner, owner 199 at stand_areas, -1 at held_points), while
  heights.json keeps the whole core box. Either the narrowing never cuts into the core box (CORE_KEEP kept whole: a knife ridge 6
  units wide at the room) or the core written to heights.json shrinks to the points the room keeps (plate moved with it). The user's.
- Dry run (planes stage over all 62 tiles, s1128n's write snapshot; step 3's census on all three) main / step 2 / step 3: walk peaks
  43 / 1 / 1 (step 2's old census read 2: 112463 N was the random way), stand (no canyon) 12 / 9 / 9, seams 89 / 25 / 23, cells
  127 / 123 / 123, set_in 4 / 4 / 4. Step 3 against step 2: 116 points moved over 3, 18 floors over 0.05 (7731 -2.33, back to step 1's,
  7623 +0.73, 11315 -0.6, 38004 +0.59; not traced one by one). Ceilings: ground_walk_peaks 1, ground_stand 9, ground_seams 23.
- Left: the crest/canyon narrowing above (decision), 101918 E (3.5 on one column of a cleft's doorway, not replayed), 6 dry hollows
  off crests and canyons (22456, 99911, 8310, 2169, 96414, 11820: 1-2 rim points, 1.2-3.7), 8549 with the laptop's Crack valley.
**Step 4 (branch fix/b7-step4, 2026-11-29; the user's option b, ADR 0168):**
- A crest's or canyon's member keeps as its core the points the narrowing leaves it: canyon_planes._take() (crests and canyons
  both) shrinks the member's core box to the box of points it still holds (bake/core_claims.py narrowed(), kept_box(): the peel
  planes_faces already used for plates), so heights.json `core`/`inset` and the plate (`c`, `rim`, `f`, `tilt`) follow it. The
  ridge's and canyon's shape is unchanged. Never under 2 x 2: such a member keeps its core whole and is listed (planes_faces.json
  tiles `cores_narrowed`, totals `canyons.cores_shrunk` / `cores_kept_whole`).
- Dry run (planes stage over all 62 tiles on run014521's write snapshot, the merged head with main c64f0e135) main / step 3 /
  step 4: walk peaks (sides) 43 / 1 / 1, stand (no canyon) 12 / 9 / 5 (98041, 6964, 121029, 117816 gone), stand_canyon 53 / 53 /
  0, seams 89 / 23 / 6 (all 17 crest and canyon hollows gone, 8549 with them), cells 127 / 123 / 124, set_in 4 / 4 / 4. The one new
  cells row is 8542 beside the Crack valley that came in with main (the pre-merge step-4 run read 123); the floors that moved over
  0.05 are 8546, 8550, 8549, 8548, the Crack valley's hand floors. Step 4 against step 3: 312 points moved over 3 (164 of them
  the merge; pre-merge 148, all at the rows the shrunk cores gave up), 146 cores shrank, none grew, the smallest 2 x 2 (8 rooms);
  10 kept whole (under 2 x 2: 5003, 5037, 5040, 12724, 14241, 20929, 105895, 105896, 118263, 121031; none in the census).
- Ceilings: ground_stand 5, ground_seams 6 (ground_walk_peaks 1).
- Left: the 5 stand rows (107867, 16294, 98662, 11899, 7298: 3.0-3.9), the 6 dry rim hollows off crests and canyons (22456,
  99911, 8310, 2169, 96414, 11820), 101918 E (sides, 3.5), 8542's cell (Crack valley).
- Parked 11-29 (not one rule, three separate causes): 5 rock spots in floors (107867, 16294, 98662, 11899, 7298:
  stand 3.0-3.9), 6 dips at crest/canyon rims (22456, 99911, 8310, 2169, 96414, 11820: 1-2 points, 1.2-3.7), one cleft
  doorway (101918 E, 3.5). Each needs its own look; the ratchets (ground_stand 5, ground_seams 6, ground_walk_peaks 1) hold
  them from growing. 8542 stays with the laptop's Crack valley. Next on goal 1: B3+B11.

## B8. Flicker: two surfaces drawn at one height (z-fighting)

**What the player sees:** the ground, a pier's underside, a ladder, an up/down plate or a whole street flickering as the camera moves
("flickers like hell", "two grounds mix, something green and city ground", "flicker BELOW the pier").

**Mechanism:** two layers laid over one place at one height: the world land and a room/space plate (a vacated or displayed room's cell,
a miniature's pad), a deck/pier and the water/land under it (bake/deck_plates.py, bridges_under.py, dock_*.py), flat props flush with
the floor (FIX.571: flower beds, fountain pool, door sills, chessboards), the frame land and a room floor (FIX.504/507), a way plate
and its hole lining (MAPEDIT.1285). No single bake stage owns "only one surface per place".

**Detector:** `tools/flicker_census.gd` (Godot, per room list: pairs of layers within 0.02 over one point) - NOT map-wide and needs
Godot (not run in this sweep). FIX.620 asks for the map-wide version scored against 16 tickets. A bake-side detector is possible
without Godot: for each world cell, the set of baked surfaces (land, plates, decks, water reach, frame land, socket pads) whose height
there lies within CLEAR of another's; count cells with two.

**Tickets:** FIX.620 (A3 cluster, 16 map edits), FIX.571 (props flush with the floor), FIX.504 (frame land over instance floors;
client fix measured 109 -> 0, not landed?), FIX.507 (land room on a water reach under its sheet), FIX.338 (bridge ends), FIX.378 (Mighty
Tree Bridge drawn twice), FIX.674/FIX.565 (vacated cells drawn twice). MAPEDIT.196, 214, 270, 413, 778, 805, 860 (Rivendell 105219),
913, 916, 919, 936, 957, 978, 1135, 1237 (118677 bridge over a pool of darkness), 1245 (1647 Light Jetty, below the pier), 1248 (1618
Fishing Pier, below the pier), 1285 (14532 up/down plate flickers).

**Proof rooms:** 1647 Light Jetty and 1618 Fishing Pier (Grey Havens: flicker under the pier: deck vs land/water); 105219 White
Platform with a Pavilion (props flush with the floor); 14532 A Wooded Ridge (the way plate). **GOOD room:** a pier that does not flicker
(the user said at 1647 "the pier is ok": the deck itself must not be counted).
**One-rule fix:** one surface per point: every baked layer that lays a ground (plates, pads, decks' undersides over land, frame land,
flat props) either replaces the land there (the land is cut or lowered under it by a fixed gap) or is lifted by a fixed clearance;
the bake writes which layer owns each cell. **Bake:** yes for land/decks; props and frame land are client-side. **Risks:** a still
picture cannot show flicker (the user decides live); many owners (bridges, docks, props, frame land).

## B9. Ground and rock materials from the words (ice, hewn stone, frozen pool, stated floors)

**What the player sees:** an ice cave drawn as brown/grey rock ("this are actually ice walls!"), a frozen pool as a matte pale disc,
hewn stone with a poor texture, a column with no proper texture, a stable floor as a flat slate-blue sheet with a grey cross (Bree
117613-117615), cobbled plazas painted as dirt.

**Mechanism:** three separate material vocabularies: the land faces know ice/chalk/clay (`bake/face_kinds.py KINDS`, `side_compose.py`
"ice" family, `cover_codecs.py ROCK_FAMILIES`); the cave shell's rock only takes tones soot/damp/rust/pale (`bake/cave_shell/tone.py
TONES`, `of_text()`) and no material; room floors take terrain paint and the reading's `floor` is read by no stage (FIX.444: 13308
`floor: cobbles` painted dirt; verdicts.ground unread). Water features inside caves (a frozen pool) are props/plates with no material
of their own.

**Detector:** NO DETECTOR. A map-wide census: for every room, the material its words state (ice/frozen/glacier, hewn/carved, cobbles,
flagstones, planks, marble) against the material the bake gave its floor, walls (shell tone or kit) and faces; count rooms where the
stated one is not drawn. FIX.444 already counted the floor half (verdicts.ground: grass 6,934, rock 5,371, dirt 4,300, flagstones 759,
boards 918, cobbles 258 ... read by no stage).

**Tickets:** FIX.766 (map-tier reds 2026-12-01: Escape Route masonry, lava over its floor), FIX.444 (stated floors and water words unread), FEAT.313 (people's paved floors), FEAT.174 (covered floors as ground
texture), FEAT.354 (terrain improvements), FIX.517 (orange mouths: tone), FIX.640 (8438 lit against sky blue), MAPEDIT.1269 (119310
Glacier Lake: frozen pool needs a texture/model), MAPEDIT.1271 (119319 Narrow Crevasse: ice walls), MAPEDIT.1256 (116335 Old Grave
Chamber: hewn stone texture), MAPEDIT.1217 (109774 Hewn Halls: a column with no texture), MAPEDIT.1175 (dwarven stonework? hewn?),
MAPEDIT.1249 (Bree stable floor slate-blue sheet), MAPEDIT.983 (trail texture on the room's sides), MAPEDIT.1188 (desolate wheat field).
MAPEDIT.1251 (97368 Dum Khazdul: far objects lit as if sunlit underground) and MAPEDIT.1257 (lantern too weak) are LIGHTING, not
material: listed under "could not place" below.

**Proof rooms:** 119319 Narrow Crevasse (ice cave as brown rock; shell owner natural, tone ""); 119310 Glacier Lake (frozen pool disc);
13308 Ost-in-Edhil plaza (stated cobbles painted dirt). **GOOD room:** a chalk/limestone cave whose shell takes "pale" from its words
(any room with tone "pale"), and an ice FACE on the land (side_compose "ice") - the detector must count those as met.
**One-rule fix:** one material vocabulary read from the words once (the reading's material rows) and used by every drawer: land faces,
shell rock (add ice, hewn/worked stone as materials, not just tints), floors (the stated floor wins over terrain paint).
**Bake:** yes (shell tone, paint). **Risks:** new textures may be needed (ice rock, hewn stone): model/texture requests go to
docs/model-requests.md; GPU cost of the floor shader (FIX.575).

## B10. Ways up and down: the hole, its plate, its arrow and what stands over it

**What the player sees:** the down arrow hidden in the rock (troll caves 118893 "the exit from D did not reach out far enough up",
118904 "stand to the knee in the stone ... arrow in the stone"), an up/down plate flickering (14532), a ladder of the room north
sticking through this room (109518), a way down drawn as a black upright square (518), no dark opening in the ruin over a way down
(13189), a stone too small to cover the hole (MAPEDIT.1181), a plate too small to hold its opening (FIX.606).

**Mechanism:** the way's opening is placed by the game (RoomGround.HOLE_REACH 2.15 + HOLE_MARGIN 0.5; `hole_on_plate()`) on a plate
the bake sized without it (bake surface `plates`); the arrow is set at the floor's height, under a shell or land lid that the bake laid
over the way's cell (the shell's `place.vertical` list in `rooms.py:load()` gets no shaft cut tall enough for the arrow); ways up are
drawn from words at runtime (FEAT.272) with no check against the room above.

**Detector:** `tools/arrow_census.py` exists (arrows of far ways; not run here); FIX.606's rule (every room with a visible way down has
a plate holding its opening) has no census. A map-wide detector: for every vertical way, the opening's disc inside its plate (yes/no),
the arrow's point above every shell/land face over it (clearance), and the way piece's box against the neighbouring room's rectangle.

**Tickets:** FIX.764 (map-tier reds 2026-12-01: stairwell 60837 away, trapdoor 12926, plate 101676, door leaves over the floor), FIX.725 (stairs_smoke), FIX.606, FIX.524 (black upright squares, 518), FIX.523 (Rivendell 8050 stairs/arch), FEAT.272 (ways up/down from words),
FEAT.186 (horizontal exit over several storeys), FEAT.387 PARKED (caves going down in an L) - needed by MAPEDIT.1263 (119261 "should be
1w, then the exit down may be a slope or stair going D E"), MAPEDIT.1281-1283 (14676-14679 crevice dropping), MAPEDIT.1268 (119136
Stone Staircase), MAPEDIT.1276/1277. MAPEDIT.1260 (118893), 1262 (118904), 1285 (14532), 1291 (13189 ruin + way down + "foliage" door),
1211 (109518 ladder through), 1181, 1213/1214/1220/1221 (rooms to place over/under their up/down exit: layout, see below), 270, 978.

**Proof rooms:** 118893 Above a Dark Pit (arrow under the rock, shell natural); 118904 Long Slope (arrow and figure in the stone);
13189 End of Animal Track (no opening in the ruin's hole); 518 Foothills (black square). **GOOD room:** a shell room with a way down
whose arrow shows (pick from FIX.639's chasm turns where the shaft is open, e.g. 60816 at the rim).
**One-rule fix:** the bake owns the vertical way's footprint: it sizes the plate to hold the opening (FIX.606), cuts the shell/land over
it to the arrow's height (a shaft or a lid opening), and writes the opening's spot; the game reads it and never re-places. **Bake:** yes.
**Risks:** FEAT.387 (L-shaped descents) is parked; rooms "placed over their exit" are layout work (hand/found), not this stage.

## B11. Models on sockets and gems: houses, special objects and way-in models sitting on the land

**What the player sees:** a house door standing 1 m in front of the house (17235), a house on water or in the air (Shelter 1152, A Small
Hut 973), a portal model floating 1.0-1.1 over its ground (tent 101283, Entranceway), a door under the land (12861, 7488 W), a miniature
house too small on a green pad (15922), special objects (gems) not seated on a level bed.

**Mechanism:** `bake/house_pads.py` / `house_solve.py` (the socket pad levels the land, FIX.668 landed 8d5612618), `bake/building_fronts.py`
(`unlaid` rows, mouth_seats.json `buildings`), `bake/socket_bed.py`, `socket_fit.py`, `gem_*.py` (gem beds, FEAT.349/350); the game's
`building_front.gd` stands a front and never moves it off water. The model's door point is the model's own, not snapped to the room side.

**Detector:** partial: tests/entrances_smoke.gd and rules_build_smoke (BURIED_LIMIT 1.5, floats), tools/gem_spec.py check (per gem),
tools/house_models.py. No single map-wide census of "model base vs land under it, door point vs room side". A detector: for every
placed model (house, gem, portal, mouth frame), the land under its footprint (min/max vs base), water under it, and the distance from
its door point to the room side it serves.

**Tickets:** FIX.659 (houses of FEAT.271 step 3 on water or in the air), FIX.665 (doors under the land), FIX.648 (Entranceway portal
floats 1.1), FIX.595 (tent floats 1.0, portals with no model), FIX.668 (landed; to shots), FIX.629 (white boxes, floating platform at
4724), FIX.465 (fixed object drawn twice), FEAT.271, FEAT.230 (model seats), FEAT.348/349/350 (sockets and gems), FEAT.324. MAPEDIT.1244
(17235 door 1 m in front of the house), 1255 (15922 small house on the pad), 1272/1273 (buildings spanning two rooms / long building),
1230 (ruins not a house), 1203/1204 (tower as a fort, an instance), 1292 (guard house not dwarven tower), 1235 (black altar missing),
1216 (huge black portal missing), 1209/1222/1267/1219 (props models: bags, bedrolls, throne vs chair, cobwebs - model requests, not
seating).

**Proof rooms:** 17235 Courtyard of the Waterside Inn (door 1 m off the house); 1152 Shelter (house on water); 12861 south (door 1.7
under its ground). **GOOD room:** 692's west example of FIX.668 (house socket levelled, passed the verifier 11-27).
**One-rule fix:** every model is seated by one bake seat function on the final land: level pad under the whole footprint, never on water
(move along the side or refuse with a loud row), the door point snapped to the room side. **Bake:** yes. **Risks:** overlaps B3's seat
function (same API should serve both); FEAT.271 houses are mid-flight in another session.

## Tickets I could not place in a block (not cave/wall/ground mechanisms, or layout requests)

- Layout and instance requests (hand/found layout, not a bake stage defect; they need the user's room placement, some need the parked
  FEAT.387): MAPEDIT.1212, 1213, 1214, 1215, 1220, 1221, 1224, 1225, 1234, 1253 (remove a false exit down: an override), 1259, 1263,
  1266, 1268, 1270, 1276, 1277, 1279, 1281, 1282, 1283, 1286 (move rooms), 1287, 1288, 1290, 1204, 1254 (its instance half).
- Lighting underground: MAPEDIT.1251 (97368 Dum Khazdul: far objects lit as if by sun, a bright border that moves away), MAPEDIT.1257
  (lantern too weak), FIX.639 part 2 (light the chasm floor), FIX.640 (cave lit against sky blue). One mechanism (the underground
  fog/sky of RoomSky), its own block if wanted.
- Water inside/near caves and causeways: FIX.679 (outside stream drawn into the Smugglers' Burrow view: a render/water-layer rule),
  MAPEDIT.1238 (underground morass), MAPEDIT.1236/1237 (causeway missing, flicker on the broken road), MAPEDIT.1280 (crumbled bridge),
  MAPEDIT.1265 (bridge not on its banks), MAPEDIT.1233 (landing too large).
- Doors fitting their opening (door kind/size, not walls): MAPEDIT.1210 (109510 door does not cover the tunnel), FIX.448 (door shapes
  do not match), FIX.443, FIX.670 (doors read the previous bake's table), FIX.632, MAPEDIT.939. Close to B3/B5 but a door-look stage.
- Models and props wanted (model requests): MAPEDIT.1209, 1219, 1222, 1223, 1235, 1243, 1267; forest density MAPEDIT.1274, 1275.
- Tests/tooling reds touching these areas but not defects themselves: FIX.554, FIX.559, FIX.633, FIX.644, FIX.651, FIX.669 (smoke),
  FIX.386, FIX.445.

## Proposed order (biggest visible harm per effort first)

1. **B5 closed sides in local spaces drawn as nothing** - the most glaring ("no wall, ground missing" in the Prancing Pony, camps,
   cellars, towns); build the "what closes this side" detector first (pure Python over edges + frames + shell owner, no bake), then one
   rule in the edge/side record. Mid effort, one bake.
2. **B2 owner rule (rock vs kit)** - small code (one words-first rule in `owner_of()`), clear user rulings (ADR 0136), removes the
   ruined-kit "openings everywhere" and burrow-as-house cases; the 282-room list is ready for a Fable/user call on Passage/Tunnel.
   Bake it together with B1.
3. **B1 cave shell cut ends and lid holes** - detector exists (open_edge 200, cut_end_gap 78, way_uncut 23); add the lid_hole class,
   then the jamb rule; same shell bake as B2.
4. **B7 land peaks (planes solve)** - detector exists and is cheap (1 s); turn it into a ratchet, fix the stand-area/joined-side rule;
   whole-world rebake, so batch with the water-first combined bake.
5. **B3 mouths fitted to the place** - FIX.548 just landed; add sill/size/same-model-everywhere measures, then one seat rule shared with
   B11.
6. **B6 miniature walls** - small counts (7, 23, 1), western Fornost excluded (Cities Icons); one-owner-per-line rule.
7. **B10 vertical ways** - arrows and plates; bake-owned opening spot.
8. **B11 sockets/gems** - after B3's seat API (same function).
9. **B8 flicker** - many owners and needs live looks; a bake-side two-surfaces census first.
10. **B9 materials** - needs textures/models; detector (stated vs drawn material) is cheap and can be built early.
