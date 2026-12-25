---
id: "FEAT.226"
kind: "feature"
status: "done"
priority: "P1"
area: "bake/land"
renamed_from: []
owner: "unassigned"
landed: "d85ed13fc05e 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.226 — Landform field: hills, perches and cave-mouth humps from compiled objects
## Goal and scope

Hills before canyons. A bake stage `landform_field` after side_land.apply() reads the compiled objects of FEAT.225 (`features.json`, `room_land.json`) and stamps what the objects say; it replaces per-room rings and name regexes (bake.json heights.landforms, hill_country's window, LANDFORM_RING membership) as the one decider.
- Hills: 2,429 outdoor hill-named rooms form 837 exit-connected chains (largest 90, 48, 44). A chain along a line is a ridge crest whose axis is the group's longest exit path; crown at the summit member, flanks falling to the foot neighbours; the walked line itself rises (today nothing raises the ground under it). Every closed side gets a face or a slope that reads closed (faceless_max set, then falls).
- Perches: 780 outdoor up/down pairs; the upper room's cell is a raised stand with a cut face toward the lower; the lower room's side toward it is that face (MAPEDIT.553, tree decks above their parent).
- Cave way on flat ground (FEAT.224): a hump at the mouth, a rock formation by preference, per the reading's `mouth` setting; the record `mouth` is written by the bake. Closes FIX.375, FIX.376, FIX.370, FIX.314 if the fade fix rides along. Deletes CaveHole, CaveMouth.rises, model_footing's land tests, the cliff_side land_scale clamp, the OLD_FACELESS class.
- Also landform_facts: `cliff_top`/`ledge`/`plateau` stand over their drop side, `cliff_foot` under it; `rock_stands`' flat-land veto goes once the compiled heights replace it.

## Acceptance

- tests/test_landform_field.py on synthetic land: crown room face at least 4 in its own cell, neighbour stands byte-identical, way corridors byte-identical, floors unchanged outside the object.
- Greenway (5345/5320, 120256, 120791), 5533 west and River Bottom look right in the user's look; side_faceless_ratchet set.

## Validation

One trial bake then one release bake (the hills phase needs both); off-screen pictures of the FIX.375/376 rooms and 5533 west; census faceless count only falls.

## Decisions and evidence

User decisions 2026-11-11: hills before canyons; a cave way on flat ground gets a hump, preferably a rock formation. Prerequisites in the plan: UNBAKED doors at 0, FEAT.210 step E and FEAT.216 no-plate seat, the vacated-cell rule (FIX.442), and Reading v2 S0 to S2.
Sources: storage-notes/reviews/fable-render-land-plan-2026-11-10.md B1-B2 (phase 1), fable-reading-v2-application-2026-11-11.md R1, R2, R5 and section 5 items 4-5, fable-bugs finding 2. Related FEAT.224 (the mouth, its bake half is this ticket), FEAT.196, FEAT.207.

### User report, 2026-11-12: a hillside read but not drawn (117089 Old East Road, Bree)

Screenshot: `storage-notes/user-shots/117089-old-east-road-2026-11-12.jpg`. The room card's lines show:

- Missing: "doors in the hillside wooden house · hillside · open yard and a wooden house south";
- Read, not drawn: "brightly painted doors".

The land is flat paving. A room whose words name a hillside, with houses dug into it (Bree's hill side), should get
its slope or face from the hills rules: the land rises beside the way, not under it, because the exits stay walkable.
The house doors belong to the kit or building pass. Check this room in the round-6 preview, and later in the room
record's Missing report for Bree as a whole.

## Handoff / resume

State 2026-11-12 13:30 (fix worker for pkg-1112h5's release-verify reds): all five reds reproduce on the hills preview alone (world_bake.py
--verify; main's data passes them), so all are this branch's. Rule fixes committed (a174e9501, tests 02a2a70ae), NOT yet proven on a preview:
- 107795 E door: doors.thresholds() - a point the nearer door may not hold (another room's core margin) falls to the other door (the
  join's hold left 2064,7229 at 7.59; reproduced in tests/test_inside_doors.py NearerDoorMayNotHold).
- 13669 bridge: bridges_under.under_decks() reads surface.json's 4-decimal `f` within F_ROUND (the cut stood 2.5e-5 over the rounded floor).
- E15 tilted mouths 32 > 26: tools/room_planes.py - a free room's plane falls at most DOOR_FALL (0.8) toward a portal door's side.
- 102856 N "two stand areas meet": planes_region - a portal side shared with another room counts as a face side for both cores.
- LH.18 summit 16.39 < 17: hand.summit_floors() - a summit on a room's cell raises that room's floor to its top.
Next: tools/preview_bake.sh --steps=land, world_bake.py --verify on it, then quick_gate, handover_check, push; then merge into feat/226-hills-6.

Updated: 2026-11-11 (Europe/Berlin)
Commit: feat/226-hills (hills phase step 1: code and deletions, not baked; round 4 at the head)
Implemented: step 1 of the hills phase (Fable terrain rules 2026-11-12, top-10 items 1, 2, 3, 7, 10 and the lint).
- One lexicon: data/vocab/landform_words.json (was name_lexicon.json; forms, hill_forms, families, separators), read by bake/lexicon.py;
  land_compile, side_compose and tools/separator_audit.py read it. Private hill lists left in instance_rules, planes_faces, side_compose
  (WORDS), side_facts: tests/test_one_land_owner.py KNOWN, may only shrink.
- One STEP_MAX: grid.STEP_MAX (bake.json heights.step_max) imported by closed_sides, water_verdict, surface_borders, landform_facts; the lint
  forbids a numeric step constant outside bake/grid.py.
- The landform field: bake/landform_field.py reads land_compile's objects, which tools/world_bake.py land_objects() compiles at the start of
  every bake run into the bake's folder (manifest outputs, kept "bake"; inputs tagged `read`). room_heights() lifts each hill body so a
  closed side to different land (room_land.json edge `face`) stands FACE_LEAST (grid.STEEP_MIN, 4.6) over the room across, smooth inside
  (no step over STEP_MAX), one height on one hilltop; the members are held in the clamps, so an exit out climbs. Census: heights.json
  `hills` (faces_short after the clamps). coarse_bodies/side_compose/side_frames read hill membership from the objects.
- Deleted: bake/landforms.py, bake/hill_country.py (and their tests), bake.json name_lift, landforms, landform_beside, terrain_lift HILLS,
  readings cap 2.3 and landform_cap (cap now grid.CLIMB_MAX), readings_sides rock_stands()/read_land()/land_step() (the flat-land veto:
  a quoted cliff closes its side wherever it is; no crag is written), terrain_facts' name_lift facts. The 11-07 landform_hold rule is
  replaced by the field's face rule (the user's hill-edge rule, coordinator notes 2026-11-12).
- Preview round (2026-11-11, preview_bake.sh --steps=land, captures 489/120256/457/5345): run 1 died in the planes stage on a leftover
  caller of the deleted readings_sides.read_land (side_kinds measures edge drops on the baked land; the reader now lives in
  bake/world_io.py cell_heights()). Run 2 showed plateau towers: the smooth-inside rule raised every member to a step under its
  neighbour, so a hill body lying along a long slope (15155's, 21-89 m) rose 50-64 m. Fixed: the lift never makes an inner step
  steeper than the solve had it or than STEP_MAX, and a face lifts at most FACE_LIFT_MOST (two storeys, 9.2); faces asking more (the
  terrain map puts the land across far over the hill) are counted as heights `hills.faces_beyond`. Run 3 PASSED (1190 s).
- Census of run 3: hills bodies 1168, rooms 3733, lifted 1229, faces_short 330 (after the clamps), faces_beyond 31; largest hill lift
  9.2. land_compile marks 9,327 directed face edges (built/plain/cave/hill...), but only hill-member -> non-hill faces (1,546 directed,
  1,206 with heights) lift anything; the rest are marks for side looks.
- Limestone Hills 489: 11.66, a 4.5 step over 488 (north) and 5.1 over 502 (west), exits east/south 2.4 or less; in the capture the step
  reads as a soft rise, not an abrupt face (the edge's look is `slope`/`bank`: land_edges' look, not the height, decides how it is drawn).
Validation: python tests of the touched modules (landform_field +2 rules: a long slope keeps its slope, a lift stops at two storeys);
quick_gate PASSED 148 s at 412d58d1b; handover_check ok, reds shared with main: none. side_drawer_ratchet_smoke ok on the preview;
side_one_drawer_smoke on the preview: check (k) red on main too; NEW red: 255 north and 256 west (Bend in the Cliff Path, Path above the
Cliffs) drawn by both SideDraw and the room's own nodes (a quoted cliff now closes its side on level ground, the bake draws it, the room
builder still stands its nodes there).
Round 2 (2026-11-11 evening, code only, NOT previewed: the land previews of other worktrees held the machine past the 30-minute wait):
- The face's look: room_land.json `look` is read by no drawer (the handoff above guessed it). The planes drew 489 north soft because
  room_planes held the floors room to room only: 489's plane tilted down and met 488 at the side. Now every hill face
  (landform_field.face_pairs()) is a side inequality in tools/room_planes.py: at the side's middle the member's plane stands FACE_LEAST
  over the plane across (report `hill_faces`, unmet `hill face`); side_kinds_step then makes it a 78-degree earth face (or the words'
  angle). land_looks: a closed high-vs-low side is rock_step or steep_bank, never `slope`.
- 255 north / 256 west drawn twice: the client's SeaCliffs (cliff top over the sea) built its rock face on a side the bake now closes
  and draws; room_sides.gd skips SeaCliffs on a baked side. side_one_drawer_smoke on the round-1 preview with the fix: only (k), the
  same 7 rooms as on main (storage/hills-226/side_one_drawer_smoke2.log, side_one_drawer_main.log).
- The 119 movers, replayed from the round-1 solve snapshot (solve stage only, cap and hills varied): readings cap 2.3 vs 6.9 changes
  little (240 vs 236 rooms over 8 from main's story floors; broken reading orders 1121 vs 1098); the HILL LIFTS make them (124 without
  hills; orders broken 583 without, 1098 with). 8167/8174 did not move in round 1 (105.9 on main and preview, floors and land alike).
  Rule broken: two held hills a few walks apart left walks over their limit (fields 13917-13918 7.2 apart, limit 2.4; walks over
  their limit 1331 main, 1392 round 1). Fixed in room_heights: a walk still over its limit after the clamps lets the hill members go
  (second clamp pass); replay: over_limit 1149 (under main), faces_short 330 -> 340, 489 keeps 4.6/5.1. Test WalksFirst.
- room_heights' report keeps `hills.short` and `hills.beyond` whole (world.json heights.hills). storage-notes/hills/faces-31.tsv: the
  31 faces_beyond cases (from the replay; faces_beyond is read before the clamps, so the preview's list should match: check).
Validation (hills worker 3, preview of 355420dca, tools/preview_bake.sh --steps=land, PASSED): heights.hills bodies 1168, rooms 3733, lifted 1229, faces_short 340, faces_beyond 31 (the 31 rows equal storey-notes hills/faces-31.tsv by room and room across); planes.unmet["hill face"] 29, planes.hill_faces 1125. Smokes with MUME_WORLD_FINE=preview: side_drawer_ratchet_smoke ok; side_one_drawer_smoke red only on (k), the same 7 rooms as main (7270, 7535, 8107, 107803, 112767, 116749, 118575). quick_gate PASSED (223 python modules). Land objects now ship in the world pack (landform_groups.json, room_land.json.gz, manifest "world"). OPEN: capture 489 does not show the steep north/west faces: the room stands on a soft rise, the white rock faces drawn are SW and NE of it; the face lift of 489's N/W sides needs a look (is its side in the 31 beyond or 340 short rows?).
Round 3 (hills worker 4, 2026-11-11 night; preview of f983ae2ed, refactor 92ebe10c3 replayed to the same counts): WHY a lifted face ended
short, traced on 489 through the stage snapshots (02-solve ctx, replayed with tools/world_bake.py --from-stage solve, BAKE_STOP_AFTER=story):
three solves moved floors after hill_lifts() and only the first and last knew the face. (a) room_heights' clamps: the lifted members are
held and the room across is pulled up by its walks to other members (488 walks to 487): 340 short at the end of room_heights, of them
119 the foot raised, 40 a member let go by the walk-release pass, 151 members that take no lift by design (river channel, raised up/down
pair, silent rooms), 18-31 beyond. (b) the story's solve (story_enforce) had no face at all: its springs pulled 488 up 0.30 and 502 up
0.60 under 489 (489 over 502 5.14 -> 4.58); short 340 -> 436 there. (c) the planes then moved middles again (502 +0.9) though they hold
the face at the side's middle. Fix (one rule, landform_field): stand_faces() = lift, clamp, lift again over the clamped land, at most
FACE_LIFT_MOST over the solve in all, until the faces stand (room_heights passes its clamps); face_rows() = every face standing when the
story's solve starts stays an inequality of it, weight 0.03 (under a walked step's 0.3: the exits win). Walks over their limit: room
heights 1149 -> 1164, after the story 1789 -> 1803 (+14; weight 0.1 gave +27).
Census, before -> after: heights.hills faces_short (end of room_heights) 340 -> 252, lifted 1229 -> 1364; short after the story 436 -> 242;
short on the final floors (middle to middle) 567 -> 441; planes unmet "hill face" 29 -> 31 of 1125; faces_beyond 31 (unchanged).
489: floor 12.46 over 488 7.34 (5.1, north) and 502 8.85 (3.6, west; the planes raised 502 0.9 after the story's 7.49).
Captures (storage/tmp/preview-indemma-hills/capture): 489 STILL a soft grassy rise north: the drawn land climbs 7.3 -> 12.4 over six fine
points (both rooms' inset bands); 255 drawn once (sea cliff); 8174 at 105.88, as on main, its plateau walkable in the capture.
Second cause, NOT fixed (one preview spent): the face's look. planes_region.side_kinds_step() takes the first angle a word or side fact
gives (45/60) even where the hill rule's ANGLE_EARTH (78, letter C) is steeper, and a T face is a ramp over both inset bands; a drop under
pf.face_drop (1.5 for hills) at the side's middle is a `slope`. On this preview the hill-face sides drew C 722, T 307, S 316, F 20.
Round 4 (hills worker 5, 2026-11-11 late; preview of the working tree at c9ff26183, PASSED land 1563 s; captures 489/255/8174):
- The angle: bake/side_angle.py (side_kinds_step's angle choice moved out; planes_region.py 1387 -> 1358): a hill face
  (PlanesContext.hill_faces, from landform_field.face_pairs()) is at least ANGLE_EARTH whatever gentler angle a word, a side fact, stony or
  soft land gives (landform_field.face_angle(); a sheer 84 stays), with the hills' face drop/ramp whichever room stands higher. Planes
  report planes_faces.json `hill_face_sides` (kinds, reasons, every side's row). Of 1150 hill-face sides the planes saw: C 1125, W 10
  (walked), S 8, F 7; 492 of them were raised from a gentler angle (soft land 176, words 165, stony 100, side facts 43, CLIMB 8).
- The middles: tools/room_planes.py holds every face standing in the story's floors middle to middle ("hill face middle", weight to
  FACT_INEQ_MOST, under the walk caps' 1e6). 489 now 13.33 over 488 7.20 (6.1) and 502 8.72 (4.6).
- Census before -> after (final floors, all 1206 face pairs with floors): short 488 -> 224; heights.json side letters C 722 -> 824, T 307 ->
  326, S 316 -> 196, F 20 -> 19; planes unmet "hill face" 31 -> 32; faces_beyond 31 (unchanged); walks over their limit on the final
  floors (map compass exits, step_max / rough / climb) 2294 -> 2350 (+56); before the planes unchanged (room heights 1164, story 1813).
- 489 north is STILL a soft rise in the capture, and it is NOT the angle: the planes' record of 488-489 was already C (78, "a hill's
  earth cliff", drop 7.55 at the side's middle) before this round. The fine land climbs 7.2 -> 13.5 over seven points (column 3260, rows
  1892-1899) while the west face (489-502, also C) is one abrupt step (8.7 -> 12.0 at column 3254/3255). So the face band
  (planes_region.face_bands_step()) does not take on 489's north: suspects its `valid` mask (a third stand area: 487 lies NE beside
  488, CORNER_CLEAR) or a later pass smoothing it; heights.json `sides` letters are rewritten on the final land (closed_sides), so the T
  there is the land's, not the planes'. No tile replay tool exists: the next worker needs one (run_region on tile T007 [29,63,-83,-49]
  with ctx.result["debug"] band_w/band_pair dumped) to see which.
- 255 drawn once (one stone line at the sea cliff top); 8174 a walkable boulder plateau.
Validation: tests/test_side_angle.py (6 rules), test_face_kinds +1 (a hill face is a cliff whatever gentler fact or land); quick_gate
PASSED after merging origin/main (225 python modules).
Round 5 (hills worker 6, 2026-11-12; merged origin/main at 20c2a6e95, one conflict in tools/world_bake.py's imports resolved by hand;
previews of 20c2a6e95 and 0e6541653, both PASSED land; captures 489/488/255/8174):
- Cause of 489's north ramp: the planes' corner rule (face_bands_step: no band or top where a third stand area lies within
  CORNER_CLEAR of the second). 487's stand (core to 488's east edge, inset 0) is within 2 units of the second room's along almost the
  whole 488|489 gap, so the side had one band point; the membrane drew the 7.55 drop as a ramp. No later pass smoothed it: the tile's
  own solve ended the ramp (tools/side_trace.py: band_w 0, `newstyle` = the final land; the join and every later snapshot unchanged).
- Fix (one rule for every face, Fable 2026-11-12): bake/face_zone.py side_strip(): along a face pair's shared side less CORNER_END
  (2 units) at each end, within half a cell of the side line, outside both stand areas and every third one, the pair's band and top
  apply whatever stand is near; the corner rule holds only at the side's ends. Test CornerOnlyAtTheSideEnds.
- Tools: tools/planes_tile_replay.py RUN INPUTS --cells=X0,X1,Y0,Y1 --dump=DIR (one planes tile from a snapshot run's `write` world,
  its region arrays per step, about 8 minutes); tools/side_trace.py TRIAL A B (the land across a side in the tile, every snapshot and the
  output). The surface inputs pickle is deleted after a bake: copy it from the planes stage's scratch folder while the bake runs.
- Census before -> after (final land; census script in the worker's scratch): hill-face sides with a drop of 3+ drawn abrupt 855 -> 951,
  soft 210 -> 114; other closed sides with a drop of 3+ abrupt 843 -> 902, soft 495 -> 436; hill-face side letters on the final land C
  796 -> 856, T 309 -> 249, S 82, F 15; floors unchanged: short faces 224, faces_beyond 31, planes unmet "hill face" 32, walks over their
  limit on the final floors 2442 (compass exits, same z).
- 489 north on the final land: 7.2 -> 13.6 over one or two points along the middle six columns (C); the ends near 487's corner ramp
  over three points. Capture: 489 stands on an abrupt rim toward 488 with a row of boulders; its face is grass-coloured (the face
  kinds paint it earth/grass, not rock): reads as a step, not yet as a cliff. West face rocky. 255 drawn once; 8174 walkable.
- The 224 short faces (round-4 preview, same floors): 48 involve an indoor/tunnel room (tents, huts, caves: 71 of 1206 face pairs
  touch one; a face toward a room that is not land is a rule question), 20 water across, 52 lifted but the foot or a clamp left it
  short, 41 members not lifted (channel, raised pairs, silent), 48 stood at room_heights and were lost in the story or the planes,
  15 beyond. Not the 489 class; not fixed.
Round 6 (hills worker 8, 2026-11-12; preview of 2d4b88d68, PASSED land 1726 s; captures 489/488/8191/2004/8174):
- One piece: bake/abrupt_face.py owns the abrupt face for hills now and canyons next (canyon-design-2026-11-12.md section 4): Face,
  OWNERS (hill, canyon, fall, cliff), angle(owner, ang, why) (was landform_field.face_angle), side_strip()/pair_points() (was
  bake/face_zone.py), band()/profile() (out of face_bands_step, same numbers), material(owner, descs), census()/summary() (planes_faces.json
  `abrupt_face_sides`, by owner; was side_angle's hill census and `hill_face_sides`). PlanesContext.abrupt_faces {pair: owner} replaces
  hill_faces; side_angle.choose(..., owner). Deleted: face_zone.py, face_angle, hill_census/hill_summary. Not done (canyons R2): hold(face).
- Why 489's north read as grass: its faces were already chalk (limestone words), but the face stands about 48 degrees over three points
  and the land shader turns open land rock only from 45-63 degrees (steep 0.3-0.55). Rule now: an abrupt face's material is rock, the
  local rock the words name (limestone/chalk, sandstone), else the area's rock, never clay or a cut bank (face_kinds.edge_kind rule 2b);
  faces.bin G bit FACE_ABRUPT marks its texels (land_codecs, generated codecs), and the shader paints them rock from steep 0.1-0.25
  (26-41 degrees; abrupt_rock_at(), also into the rooms' hold and the paint's rockish). Gentle slopes and exits stay grass.
- Census (final land, same floors and planes as round 5: abrupt_face_sides hill C 1125, W 10, S 8, F 7; scratch census by sampling
  across each hill-face side: drop 3+): drawn abrupt 776, soft 340, short 17. Abrupt faces painted rock 596 -> 773, grass 180 -> 3.
  Hill-face room sides by family before -> after: rock 517 -> 1049, clay 337 -> 0, sandstone 228 -> 22, chalk 37 -> 50, bank 2 -> 0, ice 4.
- Captures: storage/tmp/preview-indemma-hills6/capture (play/wide) and capture-faces (489 from north and west): 489's north and west faces
  are white limestone cliffs with boulders at the foot; the walks round it grass; 8191/8174 unchanged mountain land; nothing odd.
Next action: the 340 hill faces still drawn soft (a ramp over three or more points): abrupt_face hold() for hills (canyons R2 builds it);
then the indoor/water face pairs.
User decision 2026-11-12 (the no-lift hill rooms, the raised up/down pairs): "The rooms actually look correct. Bake doing heights sounds
ok though." They keep the gentle steps they have; they are not lifted into faces. Closed here. Moving the game's up/down raise for hill
pairs into the bake, with the same heights, is FEAT.273 (P3, after the ridges).
Blockers / unverified: hollows (bake.json landforms hollow) are gone with landforms.py; trench/valley lifts are FEAT.227's (canyons).
Landing bakes from read (stale.py: land_compile inputs, bake.json, the lexicon): the whole land bake.

## Update 2026-11-14 (arch worker, intake)

The user's mapedit requests MAPEDIT.589-598 (Greenway 120416/120423, 120484, 120692, 120481, 120472, 120827, 120846, 120845, 120824) are this ticket's round-7 samples (RC1 blockers/hills, feat/226-hills-r7): verify each after it lands.

## 2026-12-20 Closed hill faces

Pushed feat/hill-faces-226 @ a6c1a7d4b3. Closed hill bands now enter the held set after all existing constraints. Water and join use the same wall points. Hill faces yield to pit fill like crests. Synthetic coverage added for profile ownership, exclusions and joining. No gate, tests, bake or captures under freeze 7c6cc152a5c0. After clearance run focused tests and gate, request package proof on final heights and samples. Old 340 is historical only.

## 2026-12-21 Hill classification and rendering

Pushed feat/hill-faces-226 @97c30000973df8fbc1b6602f2c4452064ad0e12d on main f2aef37242. Horizontal one-way exits, local gentle slopes and named blockers excluded from forced hill faces. Full-strength hold only. Fix narrow ridge drop, crossing cut axis and order-dependent side materials. Two DeepSeek readers. Static git diff checks clean. Testing held. Reconcile FIX.798 level_pairs after package lands, check focused landform_field, face_kinds, abrupt_face and planes_keep tests, trial bake, check walk deltas, faceless ratchet and pictures before review.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
