---
id: "FEAT.227"
kind: "feature"
status: "done"
priority: "P2"
area: "bake/land"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.227 — Canyons as one gorge and waterfalls as top-and-foot pairs
## Goal and scope

After hills. A canyon run is dug as one gorge: 226 canyon/gorge/ravine/chasm-named rooms in 100 chains (two of 13, one of 14, an 8-room HILLS canyon) get one trench object each (floor, two rims from the `sides` cut and height, open ends where the chain leaves canyon words), the members' floors re-solved once together. Floors move only for canyons and falls: a trench or fall object may re-solve its members' floors once in the solve stage (this lets MAPEDIT.76 Canyon Trail, whose canyon floor is drawn above the trail, stop being a hand edit). Depth from a read number ("sixty feet below" is 60 x 0.46) else a class; Q1-Q3 as decided (ravine 6, canyon/gorge 10, cap 19; river in a gorge is the floor, walls outside the bank strip). Crevices, gullies and pass shoulders come from the reading's sides.
Waterfalls: 19 map pairs (a fall room up/down to its foot) and 60 rooms with water feature waterfall; today only 9 hand falls and 1 draft landmark are falls. Every reading fall with a vertical neighbour or a Bottom of/Below neighbour becomes a `fall` fact (top, foot, drop from `relief.cliff_height`/feet) through the existing water_falls machinery; hand entries stay as overrides. It rides the same solve hook.

## Acceptance

- Deep Canyon 115324-115327 walled, Bottom of the Ravine a cleft, Canyon Trail over its canyon, fissures at 120483; a waterfall room and its foot are one fall with a visible drop.
- A member floor stays byte-identical unless its object re-solves it; straight_faces 0 on cell lines; water ratchets (R1/R2/R6/R8) unchanged.

## Validation

Phase-1 spec tests extended with a trench and a fall; one trial and one release bake; captures from the walk and from above.

## Decisions and evidence

User decision 2026-11-11: canyon runs are dug as one gorge with floors re-solved once; hills before canyons. Sources: storage-notes/reviews/fable-render-land-plan B1.1, B2 phase 2; fable-reading-v2-application R3, R4; fable-reading-land-canyons (sides, form). Related MAPEDIT.76, PHASE1-SPEC in storage-notes/landforms-review-2026-11-08.

## Handoff / resume

Updated: 2026-11-12 (Europe/Berlin)
Commit: branch feat/227-canyons (round R1, on hills round 6 cde2590ef)
Implemented: round R1 compile + solve (storage-notes canyons/canyon-design-2026-11-12.md section 9).
- Lexicon: forms `crevice` (crevice, crevasse, fissure) and `gully` (out of `trench`), `canyon_forms`, `canyon_words` (deep, shallow,
  narrow, wide, overhang, beside); family cut + crevice. tools/land_trench.py reads it (its NAME_FORMS list is gone).
- tools/land_trench.py is the canyon compiler: members by C1 (named outdoor rooms, ravine/gorge verdicts, gully verdicts beside a named
  member; "near a Crevice", "Canyon Trail" and cliff tops are rims), fall cells joined by touching, axis, ends, per member depth (feet
  x 0.3, else class crevice/gully 4.6, ravine 6, gorge/canyon 10, deep x1.3, shallow x0.6, cap 19; a fall at least 13.8), bed_half,
  walls per side, overhang, material. Census `counts.trench_parts`. land_edges: a member's side with no room across is `wall`; a rim
  named for its canyon reads as the land above (no `canyon_wall` look on the trail's far side); rims are no longer of the body.
- bake/landform_field.py canyon_sinks()/sink_canyons()/canyon_clamps(): members sink their depth under the rim, the plain byte-identical,
  the clamps hold the room outside (the bed ramps to an exit), a step into a fall cell takes no clamp, never under the water beside a
  member, the channel takes no sink, canyon members take no hill lift (C10). The story keeps standing walls (canyon_rows()). Report
  height_report solve `canyons` (sunk, sink, walls_short, by_water, in_the_channel).
- Deleted (fully replaced): the parked coarse ravine (ravine_depth, water_top, RAVINE_LEAST, TRENCH, the trench records) and its readers
  (surface_features.ridge_areas trench strip, ridge_lips trench skip).
Validation: fast Python only (pick_tests: 194 modules green; tests/test_canyon_body.py rule tests). No preview bake (a package ran).
Next action: R1 preview (tools/preview_bake.sh --steps=land, captures P1-P4), then R2 (walls, abrupt_face hold). R2 deletes
gorge_features (and the memberless bridge-gorge bodies move into the compiler then), trap_features lips, chasm_bed/BED_CORE,
planes_join's chasm-bed hold, falls.py CREVICE_WORDS/DROP_DEPTH and surface_recipe CREVICE_WORDS/GORGE_WORDS (to the lexicon),
land_features clefts on members; R3 removes HS.33/HS.36 once the census shows 6577 >= 13.8 over 6791.
Blockers / unverified: the solve's effect on the real map is unmeasured (no bake). Conflict: the note says feet x 0.46; the user's
"fifty feet is 15" (side_facts.FOOT 0.3) was used.

Ridges A (2026-11-12, same branch; compile and data only, no land change; storage-notes canyons/canyon-design-2026-11-12.md "Ridges A
done", Fable R10, R11):
- Lexicon `crest_words` (names, knife, narrow, broad, sheer, both, grass, stone, top, over, drop); lexicon.crest_word().
- tools/land_crest.py (land_compile step 8): `crest` (one per hill body that says a crest: line, axis, per room half/angle/sides/
  material, walked), `saddle` (pass tops seated cut / crest / shelf / open from their own side words, crossing where the road goes
  over a ridge), `vantage` (counted only); census `counts.crest`. Shipped map: 142 crests, 8 pass tops (Redhorn 15266 shelf,
  crossing 15270).
- data/overlays/land_hand.json `horns` LH.H1 Caradhras, LH.H2 Celebdil (with the seat for Durin's Tower), LH.H3 Fanuidhol;
  bake/horns.py reader and rules; the bake reads none of it yet.
- Tests: tests/test_crest_compile.py, tests/test_horns.py.
Next: Ridges B (after canyons R2): sweep()/horn() in abrupt_face, crest_step, held points, smoothers skip; Ridges C deletes LH.3,
LH.12-16 and points bake.json's Caradhras (`{"summit": "LH.3"}`) at LH.H1.

Canyons R2 (2026-11-12, same branch; walls drawn, held; no bake run, fast Python only):
- bake/abrupt_face.py: sweep() (the cross-section off a line: bed, wall at the owner's angle, rim lip RIM_HOLD 2), hold() (held
  points into the membrane's fixed set), Guard (the join puts them back after each pass), crossings() (the C12 count), owner "bank"
  (a brook's earth bank, 50 deg, clay), canyon_faces(), canyon_summary(). Ridges B reuses sweep/hold/Guard (a crest: rim under bed).
- bake/canyon_planes.py: canyon_step (planes step after face_bands_step): axis from the body's steps plus stubs to exit/along sides,
  bed at the members' planes, fall-cell bed (floor below, at least depth under the lip), rim = the room across or bed + depth, stands
  narrowed to the bed on walled sides, bridge plates over a body no dam; settle() in held_points_step: a walk between members is bed,
  a walk out is a notch; result() -> the tile's held points (planes_faces_stage collects them, planes_join holds them: pits keep,
  banks/side land held, doors released). Report planes_faces.json `canyons`; bake/verify.py verify_canyon_exits (crossing 0).
- room_planes: canyon walls in the side inequalities (rim over member by depth at the side, canyon_rows middle to middle).
- CU2 in tools/land_trench.py: `bank` rock/earth for brook-like gullies, depth at most BROOK_DEPTH, walled.
- face_kinds: a walled member's own cell edges are its abrupt face (rock, or clay for an earth bank).
- Water: canyon members' water carved as the CANYON channel (C.canyon_members); planes_faces CANYON_WORDS from the lexicon.
- Deleted: chasm_bed/BED_CORE and the membrane's chasm-bed override; falls.py/surface_recipe CREVICE_WORDS, GORGE_WORDS, DROP_DEPTH
  (lexicon canyon_name(), fall_depths); catalogue clefts on canyon members (land_features.build canyons=).
- Narrowed, not deleted (WIP for R2b): trap_features skips canyon fall cells (inputs canyon_falls) but still draws falls outside
  any body; gorge_features skips bridges over a canyon member (inputs canyon_members) but the memberless bridge gorges (and the
  river-under-deck gorge water_bake reads from b["gorge"]) still live there: moving them into land_trench needs the bridges in the
  compiler; "a bridge spans at least its clearance" not done. Pre-existing reds on the branch base (not R2): test_project_audit
  citations in bake/horns.py and tools/land_crest.py, test_hand_layers, test_constraints_cache (order-dependent, red on f10d672d0 too).
Next: the R1+R2 preview on the coordinator's go (tools/preview_bake.sh --steps=land, captures P1-P4), then R2b (gorge bodies in the
compiler, trap_features gone) and R3.

R1+R2 preview (2026-11-12, merged main 5ecd94bc9 hills-6; preview_bake --steps=land, captures in the preview's capture folder):
- Fixed: held_points_step called canyon_planes.settle() before ctx.abut was set (every tile failed); the solve's `canyons` census
  now reaches the height report (world_bake dropped it); the two "Ridges" section citations.
- Verify: canyon walls crossing 0 (253 bodies, 107 notches); 5 FAIL: portal threshold 120663 south (1/457), ringed pit 5399,
  bridges over nothing 4 (13669 112509 116924 118738), deck land not 0.60 under 12, cave mouths tearing 17 > 15.
- Census: solve 210 bodies, 383 members, 164 sunk (median 2.67, max 27.6), 56 in the channel, 110 by water, 392 walls short;
  planes 253 bodies, 510 members, 12 falls, 20434 held (bed 15717, wall 999, lip 3718).
- Seen: P3 Canyon Trail reads right (trail 12.1-13.7 over floor 6790/6791 at -0.37, rock walls round the floor). P1 crevice sunk only
  4-6 under the rye (9.97), its walls rock prisms standing proud of the grass. P2 Deep Canyon floor flat 2.74, rim 115321 8.42:
  5.7 deep, not three storeys; floor not sloping north. P4 15252 at 112.75 under 15251 114.92: no slot (short 13.8 by 1.4 to 15279).
Next: R2b/R3 must find what holds 15252 and Deep Canyon up (sink clamps or the story) before the gorge moves.

R2b part 1, the depth fixes (2026-11-12, same branch; code only, no preview; the solve replayed from the preview's fit snapshot, the P1
tile from its write snapshot):
- Why the sinks stayed shallow (three causes, one class: something moved a member after its sink, or held it up for a walk):
  - the knowledge layer's area solves ran after the sink and re-solved Redhorn (15252 sunk to 70.1, stood back at 112.75): the sink
    now runs last in room_heights (after the areas and the silent rooms), `first` takes the same move;
  - the walk clamps held the room outside and pulled walled members up to it (184 of 400 short walls): canyon_clamps() holds a
    walled member too (the canyon wins); the exit is a notch or steps to cut: census `exit_steps` (canyon_steps(), 168);
  - HS.32 `share` made Deep Canyon one flat floor in the story: story_begin holds no share/level over two rooms of one body
    (why `canyon_body`); HS.32 and HS.33 removed. HS.36 kept: without it 6577 stands 7.2 over 6791 (needs the fall edge, R3).
- Replay: 15252 98.95 under 15251 115.01 (16.1, ask 13.8); Deep Canyon 115322 -0.74 (open north end, steps up to 115303),
  115323 -5.34, 115324 -3.66 (13.6 under 115321), 115327 0.73; P1 104649 3.91 under 104642 10.93 (ask 5.98), 104647 6.72;
  P3 6577 14.67 over 6791 0.57. Census: walls short 400 -> 215, bodies 201 (decks out), exit steps 168.
- Bridges: 11 decks (13669, 112509, 116924, 118738, ...) were canyon members by their words and sank: land_compile takes the
  settle's bridges and decks (compile_into(settle_path), --settle); land_trench never makes one a member, `bridges` lists the decks
  touching a body. gorge_features keeps the memberless bridge gorges (not moved yet).
- P1 prisms: the rim was the room across's tilted plane carried over the slot (lip 13.1 over a 10.9 field), with a FREE sag between
  (5.7) and a pair face band digging the field's edge: _edge_floor() (rim at the room's edge), the lip runs to the member's cell edge,
  no pair band on canyon/bank faces. Tile replay: field rises 11.2 -> 12.6, sheer to the bed 4.1.
- 120663 S threshold: likely the canyon side row in room_planes tilting the rim's plane (removed; the middle row stays). Unverified.
- Pit 5399: a 100-foot gully's bed; pits.judged() takes canyon members as said (bed, ringed by its walls).
- Not done: mouths tearing (107793 E, 107803 W, 111644 N new): mouth_land.apply must see the canyon's held mask (planes_join
  `faces.mask`): release canyon points inside a footprint, and leave canyon wall/lip points out of rim_steps() (E7/E12); the full
  R2b (gorge_features' bridge gorges into land_trench with "a deck spans at least its clearance", trap_features lips deleted);
  planes_join's chasm-bed hold (pits.beds_of) stays while trap_features draws falls outside bodies.
Next: one preview (--steps=land): P1-P4 captures, verify (doors, pits, bridges, decks, mouths), census exit_steps; then the mouths
and R2b, then R3 (steps cut at exit_steps, fall edge for 6577/6791, HS.36 out).

R2b part 2, the mouths (2026-11-12, same branch; code only, no preview):
- mouth_land.apply(canyon=) takes the join's abrupt_face.Guard (now with each point's part): rim_steps() skips the canyon's held wall
  and lip points and reads its bed no lower than the door's floor (mouth_body.canyon_rim()); the canyon's points inside a laid
  footprint are released (the pocket wins, E7/E12); mouth_seats.json `canyon` lists the canyon points beside each footprint and
  verify mouth_rims() reads them the same way.
- land_trench: a member or fall cell is a room on the land (the settle's surface_ids, land_compile.surface_of()): 107794 Beneath an
  Overhang (CAVERN, read outdoors, no plate) was a member and ran 107793's ravine axis through its cave mouth; 71 rooms, 25 bodies
  leave (instances, caves, cellars).
- Replay (the mouths re-laid on the preview's final land with the tiles' held points, before the snapshot was removed): 107803 W
  lays; 107793 E (rim up 6.0 over 5.9, the axis through 107794) and 111644 N (band lip over 116013's sunk bed, up 8.4) needed the bed
  rule and the surface rule, which could not be replayed: the preview's trial folder and snapshots were removed by another session's
  run before that. The next preview must show the tear count back at 15 or under, 107793 E and 111644 N laid.
- Reds: test_hand_layers and test_constraints_cache pass (py_tests.sh, a process per module); the whole python tier 258 modules
  green after mouth_land went back under 1200 lines.
Not done (R2b remainder, a fresh worker): memberless bridge gorges into land_trench (a span axis across the deck, gorge_ends(),
gorge_clear(), bed RIVER_GORGE_DEPTH / words depth, the river course water_bake.gorge_rivers() reads from b["gorge"] moved to the body),
canyon_step drawing a memberless body, the rule "a deck spans at least settle.BRIDGE_CLEARANCE over the bed" (best in the solve's
canyon_sinks for members a deck in body["bridges"] spans, with a rule test), then gorge_features deleted; trap_features lips into
one-room fall bodies like 15252, then trap_features lips and pits.beds_of deleted.

R2b part 3, the gorges and the falls (2026-11-12, same branch; code only, no preview):
- Gorges: tools/land_trench.py gorges(): a deck (the settle's bridges/decks) spanning no member whose words name a cut or a river under
  it is a body with no members, `gorge` {deck, along, reach (gorge_ends()), depth (feet, shallow 5, great 16, else GORGE_DEPTH; a
  river's RIVER_GORGE_DEPTH), river}. bake/canyon_gorge.py holds the words, gorge_ends/gorge_clear/water_beside; the surface places
  each body (C.gorges; none where water lies beside the deck), lays its bed as a soft area (the water's river runs on it,
  water_bake.gorge_rivers() reads C.gorges), the bridge plate leaves it free; canyon_step draws it (held bed, wall to the land B,
  lip; free past the axis's ends). Real map with every "Bridge" room as a deck: 79 gorge bodies (most rivers, dropped at the surface
  where water lies beside).
- Deck clearance: a body's `spans` {deck: [members in the deck's own cell a storey or more below]} and `banks`; canyon_sinks keeps
  each such member settle.BRIDGE_CLEARANCE under the deck (its height, else its banks'). On the grid no deck yet stands in a member's
  cell (spans 0 on the real map): hand-placed decks ("over" by hand, 115326) are the layout's; a settle `over_by_hand` reader is next
  if the preview shows a deck low over a member.
- Falls: land_trench.fall_bodies(): the settle's fall cells in no chain are bodies of their own (falls.fall_groups(): touching cells,
  `below` the floor below; walls to the lips, `along` toward the floor below; depth max(FALL_LEAST, DROP_DEPTH)); fall_bed() reads `below`.
- Deleted: surface_features.gorge_features, river_under_deck, trap_features, lip_line, side_toward; falls.bed_level/FALL_LEAST;
  pits.beds_of/bed_box and planes_join's chasm-bed hold (the canyon guard holds every fall's bed); the surface's fall_cells and
  canyon_falls inputs.
Next: the preview (--steps=land): gorges under 15265, 115363, 13669, 112509, 116924, 118738 (bridges over nothing 0), 15252 and the
Trollshaws chasm unchanged, lone falls (count in planes_faces `canyons.falls`) with a rock lip and a bed, pits not counting fall beds;
then R3.

Preview of R2b part 3 (2026-11-12, --steps=land at 9d41bebcc; snapshot kept in sibling storage canyon-snap-1112/):
- Floors as asked: 104649 4.09 under 104642 11.68; 115324 -4.17 under 115321 9.61, 115322 -0.74 (north end up); 6577 14.66 over
  6791 0.57; 15252 98.94 under 15251 114.92. planes_faces canyons: 250 bodies, 490 members, 27 falls, 153 notches, crossing 0.
- Verify reds: mouth_rims() crashed (mouth_land shadowed abrupt_face.LIP with its own 1.0: fixed, a tree-wide test forbids a shadowed
  import); pits 10 unsaid, all gorge beds under decks 13669, 116820, 116924 (fixed: judged() takes the gorge decks); bridges 11 decks
  with land at the top (the canyon guard put its lip back after the decks stage: fixed, the decks' points released first; 8537, 12637,
  17898, 21792, 113774 assumed the same, unconfirmed); mouths: water 7 (6), tear 16 (15, 111644 N still), threshold below 1 (0,
  112509 S over its gorge), rim 5 over (107793 E 4.6/9.9 ...; read without the lips the bug dropped); HS.2 116255 over 8264 4.62 (5).
Next: one more preview to read the mouths with their lips and confirm the decks; then the mouth reds, HS.2, R3.

Preview retry (2026-11-12, --steps=land at 4b3bf4073; snapshot in sibling storage canyon-snap-1112b/: trial keep, output, verify.log,
mouth_land.json, captures 104653 115324 15265 13669 112509):
- Green now (baked): pits 0 unsaid (judged() takes the gorge decks), bridges 0 decks with land at the top (the guard releases the decks
  first), no mouth makes a cliff of its own (0, the lips read again). Decks with land over them stay a note (13, 15265 12 points 10.0).
- Red: mouths water 7 (6), tear 16 (15), threshold 1 (0), HS.2 116255 over 8264 4.62 (5). Against main's mouth_seats: new 111644 N
  (tear, rim 8.5/4.8; 116013 of body 153 1.4 cells off), 115228 S (tear, rim 8.4/6.3; the mouth's room is itself a member of body 150),
  13815 N (water; 13813 of body 65 1.75 cells off), 780 W (tear, rim 7.6/1.6; no canyon or fall within 2.5 cells: not a canyon's);
  112509 S went from tear to threshold (the gorge deck 112509 itself: its south bank 112508 is a cave with no plate, so no abutment
  stands at the deck's south end); 14976 S is laid now.
- HS.2: no canyon, gorge or fall body within 4 cells of 8264/116255; the solve itself gives 102.375/107.0 (main 100.94/106.25), in a
  massif that moved up to 20 (8254 -20.2, 8216 -16.8): not a canyon's pull; the branch's ridge/coarse changes are the suspects.
- The mouths could not be replayed: the canyon guard's parts were not kept. Now the join keeps them: snapshot `planes.mouths`
  (bake/snapshots.py probe `extra`: fine, wet, canyon_part) in the run folder, the exact inputs of mouth_land.apply(); not baked yet.
- Rope bridge 104816 (INDOORS) was a rules' house (space:rope-bridge-2), a 0.44-cell miniature in the west of 104631's cell, on the
  crevice's east rim: the only deck spanning a canyon member that the layout put off it (257, 5012, 12637, 17898, 115356, 116798,
  116924 stand on their members). By hand (tools/place_by_hand/crevice_rope_bridge.json): over 104654, the house rejected; props
  rebaked. Not baked yet.
Next (a fresh worker, one preview): bake with the snapshot, replay the four canyon mouths from `planes.mouths`; fix 112509 S's class
(a deck whose bank is a cave: the mouth's terrace makes the abutment, or the gorge stops short of a mouth at the deck's end); HS.2 to
whoever owns the ridges.

The preview's reds, from the snapshot (2026-11-12, same branch; no bake: the mouths replayed with mouth_land.lay_all on the banks probe
(12-planes.banks) and the tiles' held parts, the solve rerun from 01-fit with solve_stage):
- HS.2 and the Dangerous Climb massif (8250-8257 fell 20 to 24, 8254 -20.2): canyon_clamps() handed every walk of the map to
  clamp_steps again with the canyon's holds, after the hills' last clamp had let some walks stand over their limit: the re-clamp let
  the hills' lifts go (2147 rooms moved, 1875 outside every body). Now a step with no member at either end is never clamped by the
  sink. Rerun: 8250 124.5 (main 124.4), 116255 106.24 over 8264 100.99 (5.25 >= 5); the canyons sink as before (104649 3.9 under
  104642 10.95, 115324, 15252 under 15251, 6577 over 6791).
- 115325 Sloping Canyon Floor: bake/slope_words.py (slope_cues, moved from room_heights) reads a sentence naming two ways under a slope
  verb clause by clause (up north, down south); canyon_sinks() keeps `rises` (landform_field.slope_rises(): the solve's wanted steps,
  word, fall, flow, climb, between two members joined along the line): the lower sinks SLOPE_LEAST under the upper. Rerun: 115324
  -4.01, 115325 -4.51, 115326 -5.01 (was -4.17, -1.33, 1.04).
- Mouths: replay 15 torn -> 10 (111644 N, 115228 S, 14654 S, 20907 S, 8490 N laid), 112509 S laid, none new; verify's mouth_rims 0 over,
  mouth_faults 0 on the replayed land. 111644 N: the canyon's free slope between its held bed and the side read as the mouth's 8.5 drop:
  mouth_body.canyon_sunk() reads land under the door's floor within 2 points of a held canyon point as its bed (listed in the row's
  `canyon`, so --verify reads the same). 115228 S: the footprint's points the mouth left as they stood (the rise 13 over the member's
  sunk floor) were read as its rim: mouth_body.stood_of()/mouth_rim(): they count as walled, listed as mouth_seats.json `stood`, read by
  verify mouth_rims(). 112509 S: a bridge room's own deck is its mouth's threshold (mouth_deck.own_deck(), pocket_fault(deck=)); the
  pocket at the deck's end is the abutment. mouth_deck.py holds the deck helpers (mouth_land back under 1200 lines).
- 780 W (tear 7.6): not a canyon's. 487's plate moved 2 points east to the side line: its east side lost its cliff letter (heights.json
  sides FCSF -> FSSF), so its flat core is no longer kept off that side and the lip has no room for a skirt; the solve near 780 is the
  same with or without the canyon pass. Left for the next preview (it may come back with the massif fix's knock-on).
- 13815 N (water): no canyon point in its window; water room 13816 stands 1.8 higher than main (solve: 0.5 of it the re-clamp, gone)
  and its water floods 2.1 over 13815's floor. Read again on the next preview.
Next preview must show: HS.2 held; tears <= 11 with 111644 N, 115228 S laid; threshold 0 (112509 S laid); water back to 6 or 13815 named;
115324 > 115325 > 115326; the massif at main's heights.

Preview 1112c (2026-11-12, --steps=land at f8823e9d0 after merging main 48f509adb, props rebaked for the crevice bridge; snapshot in
sibling storage canyon-snap-1112c/: trial keep, output, verify.log, mouth_land.json, py_tests.log, captures 104653 115324 115326 15251 6576):
- Held: HS.2 (162 held, 0 not; 116255 106.31 over 8264 101.0); the massif at main's heights (8250 123.00/122.77, 8254 120.20/120.18,
  every one of 8250-8257 within 0.3); floors 115324 -3.96 > 115325 -4.49 > 115326 -5.01; mouths threshold 0, water 6 (13815 N laid),
  tear 12 (cap 15; 111644 N, 115228 S, 112509 S, 14654 S, 14976 S, 20907 S, 8490 N laid); 780 W laid (487 back to FCSF, core as main's);
  pits 0 unsaid, bridges 0, decks with land a note (13), rim 0 over, canyon crossings 0.
- Red: rect parity 1 (104816: the bake stamps the rules' 0.44 house, the layout the hand's 1x1 bridge): found.json's `realised` still
  holds space:rope-bridge-2; not code: a found refresh after the hand placement (the found writer) clears it.
- Tear 12 vs main's 15: new 102856 N (unlaid on main as "a walk across", no canyon within 5 cells: a reason's order) and 118750 E
  (ours: 118738's gorge ends at its axis against the land 12 over its bed; the mouth read that head as its drop of 10.8).
  Fixed after the preview (f56a1e1cb, not baked): mouth_body.canyon_sunk() reads the land past a held bed's end as the canyon's WALL;
  replay of every mouth on 13-planes.mouths: 118750 E laid, nothing else changes. Expected next bake: tear 11.
- Captures: the crevice rope bridge spans the slot; Deep Canyon (115323/115324) a slot with its decks; the tower at 115326 still stands
  over the slot (Entrances' fallback).
Next: the found refresh for 104816, then a package bake (READY TO LAND only once a bake shows parity 0 and the fix).

Ridges B (2026-11-12, feat/ridges-b on 93cc97eac; land code, no preview bake yet: the coordinator gives the slot):
- Horns (bake/abrupt_face.py horn(), horn_face_angle(), Guard.add(); bake/horns.py lay(), lay_horns(), lay_flat(), with_spurs(),
  one_top(), peaks(), land_census()): the land in a horn's reach is the max of its aretes' wedges (each falling along its profile, a
  face at the horn's angle or a per-face override on each hand, a knife edge one point wide, the summit a point, a seat flat at its
  height) over the land the mountain stands on (the smoothed land on the reach's ring along the ray), the field's relief cutting only
  gullies below it (0 at the edge, full 8 units off, at most 12), nothing in the reach (and a cell past it, easing out) over the gentle
  35-degree cap, every top but the summit cut to its col (a priority flood from the summit). Laid three times: coarse land
  (world_bake land stage) and fine land before the tiles (write stage), easing out over a room's own cell only (ROOM_EARLY, so 15279's
  walls are the horn's); at the planes' join off the rooms' cells and half a cell round them, never on a plate or a canyon's held
  point, and held from there (the join's Guard: lower wins with a canyon). The `land_at_least` checks become spurs (a shoulder from
  the nearest arete down to the checked place at its height: never a top). A seat's rooms are not avoided; hand_floors stands the
  seat's room at the seat's height (seat_summits() into summit_floors(): 38005 to 190).
- Old cones: the horn wins. LH.3 and LH.12-16 stay in land_hand.json but horns.standing() drops them from the stamp, the holds, the
  summit floors and the verify; bake.json's {"summit": "LH.3"} still reads LH.3's cell (same point as LH.H1). Ridges C deletes the rows.
- Crests (bake/crest_planes.py crest_step, before canyon_step): per land_crest crest line, the strip (walk tube 3 units + the room's
  half) at the members' floors, a face at the room's angle (abrupt_face owner "ridge", least 45; plain the hill's 78) on each side the
  words say falls down to the room across's edge floor or the lowest land of the member's cell on that side, held WALL + LIP; never
  over the land off the strip; a side not 3 under the strip no face; the member's stand narrowed to the strip on face sides. Pass tops:
  one crest crossing each saddle's `crossing` room, stubs toward the top's `up` sides (Redhorn: 15270, under LH.H1's SE arete), the
  road's stand never narrowed. canyon_step starts from the crest points (lower wins); settle() keeps a walk along a crest as strip, a
  walk off a crest or pass top is a notch (crossing counted with the canyons'). Report planes_faces.json `crests`.
- Verify: statement_faults reads each horn: summit at its height and no other top (prominence over 5, off the rooms and knees);
  aretes sharp n of m reported.
- Tests: tests/test_horn_land.py, tests/test_crest_land.py (rule tests on made-up land).
- Replay on main's shipped land (the join's lay only): LH.H1 1 top at 200 (was 2: 197.6 beside it), 15/15 arete samples sharp; LH.H2
  190 on its seat, no other top (the field's 212 at 372.5,-158.9 cut to 162); LH.H3 185, no other top.
Open: 15279's west check (376.25,-150) lies between 15251 and 15279 on the road: the spur cannot stand there (the walk); the user's
"west wall" may need a word with the user. The `slope_over_walk` and `highest_road` checks are not read yet (Ridges C), nor mountain.py's
spires off in a reach (the lay cuts them anyway).
Next: one preview_bake.sh --steps=land on the coordinator's go, captures: Caradhras from 15266/15251/15279 and from afar (15242),
Celebdil with Durin's Tower (38005), 112984 Narrow Ridge, the High Pass 8209; then Ridges C.
Ridges preview 2026-11-13 (8164ccd97), fixed in code (a re-preview is needed): the join laid the horn only past ROOM_CLEAR + ROOM_FADE
round every room's cell, so the one cell between 15279 and 15264 (15280's, the Old Orc Caves door) was wholly the tiles' band, a 22-unit
step half way between the two floors (land 116 at (378,-150), wanted 150), and 15264's north-west corner the tiles' flat (rise 0.8).
Now the join passes the rooms' walks (horns.walks_of(): exits between rooms on the land; a door into a room off the land is none): off
them the horn stands from the cell's side and only raises the ring the tiles laid; slope_over_walk checks get a spur as land_at_least
ones do. Replay on the preview's pits snapshot: 150.9 and a rise of 13.9, no other change of the census, no walk moved.
Open (room-record ratchet sheer_cliff->T 80 vs 79, not fixed here): of four new rows three are noise (7956, 15235: the land the same as
main's or flat in both; 16359: the measured rise 5.0 -> 4.88), and one is the crests: 111463 "Shadows beneath an Escarpment" (words: an
escarpment rears up to the north) under crest 111764 "Crest of a Ridge": crest_planes narrows 111764's stand to its strip on its south
face, so the escarpment (22 -> 15) stands at the crest's line, half a cell north of 111463's side, which then reads steep, not a cliff.
A face side whose room across names a cliff toward the crest may need its face at the side line (a design call on the knife ridge).

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
