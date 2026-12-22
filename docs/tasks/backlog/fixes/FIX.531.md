---
id: "FIX.531"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FIX.531 — Entrance pieces stand in the middle of the parent room or outside it: one census, the root causes
## Goal and scope

The user, 2026-11-15: "One of the most critical issues is the position of instance entrances - they were placed in the middle of the
parent room, or even outside of parent room." The class, not one room: every way-in piece (cave mouth, door, hut, building front,
thicket, path marker, waymark; a miniature's door) stands on the side of the parent room its exit leaves by, at that side's line,
between the side's ends. Owned: src/runtime/world/model_footing.gd (to_side(), inset()'s no-face stand), local_space_root.gd
(stand_model(), side_door_stand()), portal_icon.gd build_path(), bake/mouth_land.py beyond_of(), tools/entrance_position_census.gd,
tests/entrance_position_smoke.gd + ratchet, tests/portal_drawing_smoke.gd. Carries fix/entrances-red (FIX.511, FIX.513), merged here
by the coordinator's word (dropped from m1115i). Not touched: side and wall code (the other worker's), building fronts' facade (FIX.520).

## Acceptance

- tools/entrance_position_census.gd measures every horizontal way from a room of the world into an instance (front and side doors)
  and every miniature's main way; tests/entrance_position_smoke.gd holds `middle`, `outside`, `wrong_side`, `undrawn` (only fall).
- No piece smaller than a cell stands a cell beyond its side, on its room's corner, or at the land plate's edge inside the room.
- cave_mouths walk-across stays at 10 (120965 N gets its pocket back); no ratchet raised.

## Validation

tests/portal_drawing_smoke.gd (rule, made-up map: a side door's front on the line; inside its room its back on the line);
tests/test_mouth_land.py (the cell beyond by the rooms' rectangles); tests/entrance_position_smoke.gd (map tier, the ratchet);
one preview bake (tools/preview_bake.sh --stale) with the census before/after and captures; plain quick_gate + handover_check.

## Decisions and evidence

Census on main b77e9717a's shipped bake, 645 ways measured (skipped: 200 ways up/down drawn as a stair, 78 looks door/none, 163 nested):

| bucket | before | after (same bake, code only) |
|---|---|---|
| edge (front on the side line) | 241 | 302 |
| set_back (seated mouth in its rock face, pocket laid, up to 4.5 past the line) | 74 | 74 |
| against_side (miniature inside the room, back on the line) | 91 | 91 |
| shallow (front 1 to 3 inside) | 17 | 60 |
| middle (front more than 3 inside the room) | 158 | 75 |
| outside (a gap past the line, or past the side's ends) | 34 | 13 |
| wrong_side | 1 | 1 |
| undrawn (seated mouth with no pocket: plain way) | 29 | 29 |

Worst before: 110774 N, 11950 N, 114169 E (path marker 15.5 units beyond the line, the latter two on the room's corner); 111371 E,
114063 S, 108136 N (thicket 13 beyond, on the corner); 97582 E, 15868 E, 96294 N and 22 more cave mouths 7.3 inside (the room's
middle is 8); 13688 E, 110394 E, 9117 N (cave mouth on the room's corner, 5.3 inside); 39 waymarks 3.5 inside; 117032 E/W,
98918 N, 5284 N (house or tower front 10 inside); miniatures 3157 N (door 21 beyond), 8181 W (24 beyond, 27 aside), 757 E (turned 90).

Root cause: no shared notion of where a way in stands. Five placers each used their own "edge of the room":
1. The layout's footprint (LayoutPlacement.place(), front_fit): pieces drawn at the FOOTPRINT's middle (PortalIcon.build_path(),
   build_thicket(), the plain cave) stood a cell beyond the side (footprint a cell deep) and on the room's corner (footprint two
   cells wide, "fit, cut to a model's"). 20 outside, 9 corner mouths.
2. The land plate's edge (GroundHeight.edge_point(), up to a third of a cell inside the rectangle): ModelFooting.inset() pulled
   every cave or door with no seat and no rock face back to it: "a plain door standing like in the middle" (FIX.515's rooms). 43.
3. The inside spot (INSIDE_SPOT 7 units, SIDE_DOOR_SPOT 5.5; the cell across is taken): the piece's FRONT stood on the spot's
   front, 5.5 to 7.3 inside, whatever its depth: 25 cave mouths, 11 thickets, 39 waymarks at the room's middle.
4. The bake's building fronts stood `inside` (bake/building_fronts.py BACK_IN, the whole house on the floor): 35 fronts 6 to 12
   inside, and 13 side huts in the 5.5 spot. FIX.520 (facade, decided by Fable 2026-11-14) owns it; not done here.
5. The bake's "cell beyond" (mouth_land.beyond_of()) read the plates' moved points `c`, not the rooms' rectangles: two rooms
   clipped at their shared side read as not adjacent, the mouth took its full body instead of the lip on the side line and was
   refused ("a walk across"): 120965 N after FIX.511 framed it rightly (m1115i's red, walk-across 11 > 10). The same fault FIX.511
   fixed in middle().

Fix: ONE rule after every placer, ModelFooting.to_side() (called by LocalSpaceRoot.stand_model(), the one path of every way's
model): a piece smaller than a cell of kind cave, door, hut, path, thicket or waymark comes with its front onto its room's side
line where the way crosses it (RectIndex.door_local()), its middle on the way's middle; inside its room (no free cell beyond) its
back comes onto the line. inset() no longer pulls an unseated mouth back to the plate's edge (only as far as the land stands over
the floor at its front). build_path() is no wider than a cell. beyond_of() reads middle().

- Fable decided, 2026-11-15: a miniature standing inside its parent room with its back on the way's side line is right (the
  miniature is the place; its body stands at the side): bucket `against_side`, not a defect.
- Fable decided, 2026-11-15: a seated mouth up to 4.5 units past the line in the face the bake raised, its pocket laid from the
  line, is at its side (`set_back`), not outside; beyond that it is `outside` (18518 N 6.7 and 11152 S 6.2: 18518 is the cave behind
  the waterfall, wanted so).
- Fable decided, 2026-11-15: a piece that stands inside its room keeps its back on the line (never pushed over the neighbour's
  cell); a front up to 3 inside is `shallow` and fine (FIX.520's facade cap), deeper is `middle`.
- Fable decided, 2026-11-15: a hand's place stays the hand's (footprint_by hand, a room's `exit:` place, hand_at, a sized gate):
  to_side() leaves it; the hand ones off their side are map edits (list below).
- Fable decided, 2026-11-15: the waymark keeps its place beside the way (2 units aside) and comes to the side line.

What is left (after: middle 75, outside 13, wrong_side 1, undrawn 29) and whose it is:
- FIX.520 (facade): 35 baked fronts inside (117032 E/W, 98918 N, 117459 W, 5284 N, 14278 N, 115363 E, 116672 E ...), 13 side
  huts inside (2773 W, 2776 W, 930 S ...), 2 doors and a town in the inside spot (120832 W, 98880 S, 115251 N).
- FIX.515 (on hold): 9 unseated mouths in rooms whose land stands over the floor up to the plate (13688 E, 110394 E, 595 W,
  8640 N, 8345 W, 5399 S, 8100 E, 118841 E, 1200 S): they need a seat and pocket. FIX.515's five new no-pocket mouths belong to
  cause 1 and 3 (13688 E and 110394 E stood on the corner of a two-cell footprint; 13448 N, 13532 E, 107795 E stand inside): its
  seats should be laid at the side's middle (to_side()'s place), then re-measured. The 29 `undrawn` are the no-pocket lists.
- Hand places (map edits): villages 120663 S, 120584 E, 117418 E, 120878 W, 120597 S; 8344 W (hut 6 beyond, 4.3 aside of a
  4-unit side); 17501 S (mouth 7.5 beyond); 8487 N; 7589 N; 107260 S; gates 17903 W, 5567 E (sized, wanted); 12640 S (MAPEDIT.539).
- Miniatures: 3157 N (the Shire's door 21 beyond Bottom of a Pond), 8181 W, 22427 E, 110539 E (8 beyond), 757 E (turned), and
  4336 E, 105508 N, 18760 E inside: each a look by hand. 122 nested miniatures and 200 stair ways are not measured yet.
- The 8604 pit of m1115i is not this branch's (the coordinator, 2026-11-15: it failed m1115l too, map-edit branches alone; 8598 E
  and 11011 S got a land plate there and 8598 E was laid beside 8604 E).

## Preview bake and verify, 2026-11-15 (land bake of 7ac862290, ~/mume/storage/tmp/preview-mume3d-entpos on arch)

- world_bake.py --verify: no FAIL. Cave mouths with nothing laid: a walk across 10 (10 at most; 120965 N has its pocket), water 6 (6),
  another mouth's ground 1 (1), would tear the land 11 (15), two stand areas 0, threshold below the floor 0.
- Map tier on it: 114 of 146 passed; no stored result of main, so the 32 reds were read against the unrelated preview of
  mume3d-m799 (main 0e093fea0, edges and sides only): 31 are the same tests there. Of the entrance tests, main's own reds are gone
  (entrances_smoke's 3 floating fronts and 3 seated doors 120965 N, 2212 S, 110231 N; rules_build_smoke's Rough Cavern 13.7:
  FIX.511/513), and two were NEW with this branch: entrances_smoke 7 doors under the land, rules_build_smoke one floating model.
- Their cause: to_side() brought six waymarks (18274 E, 111659 W, 112378 N, 117818 W, 111763 E, 112132 W) and the thicket at
  111371 E onto a side line where the land stands 1.5 to 3.4 over the level the piece was given, or falls away beyond it (seat() hung
  a foot of rock down the edge, and the box with its foot read as buried and as floating). Fixed in to_side() (1f49751ae): a piece
  that is no opening in a face is raised to the land at its front (never lowered) and stays back before a cliff or an edge, its
  front at most 2.75 inside the line (SIDE_LAND 1.0 up, SIDE_FALL 0.25 down, read across it at its front and 0.6 behind);
  seat() keeps that level before a face. entrances_smoke, rules_build_smoke, entrance_position_smoke pass on the preview.
- Census on the preview bake, final code: edge 297, set_back 74, against_side 91, shallow 67, middle 73, outside 13, wrong_side 1,
  undrawn 29 (before, main's bake: middle 158, outside 34, wrong_side 1, undrawn 29). Ratchet middle 75 -> 73.
- combat_smoke was red once in that tier and passed alone (a timing test, not this branch's). portal_drawing_smoke is red on main
  too (its side door's root has no icon on the made-up map, checks 50-54, before this branch's rows).
- FIX.515's unlaid mouths (the 02:40 list of p21b): not this branch's bake cause. beyond_of() by c and by the rectangle give the
  same cell for 111445 N, 112784 E and 16444 W (the three of its lists that are not unlaid on main now); only 120965 N changes
  (None -> 120962). p21b's log names 8 a list, so two of its five are not identified. Not included; FIX.515 lays its own seats.
- Pictures (off screen, the preview bake, play and east views; arch ~/mume/storage/tmp/preview-mume3d-entpos/capture2):
  13531 S a stone doorway on the south side line; 97582 E the opening at the east side against its rise; 110774 N the path's marker
  on the north line; 120965 N the mouth in the rock face north with its pocket; 943 W (MAPEDIT.225) the opening at the west side
  in its outcrop, no longer mid-room; 112378 N the waymark at the north side on level land; 111371 E the thicket at the east side.
  NOT fixed: 554 E (MAPEDIT.195) still a hut in the middle of the room (a hand footprint and a baked front stood inside: FIX.520
  and the tree model FEAT.170); 113001 W / 113726 (MAPEDIT.226, 227) still a flat grey slab over the shelf (an inlay door, look
  none: not a way-in piece of this rule, not measured by the census).

## Handoff / resume

Updated: 2026-11-15 CET
Commit: see branch fix/entrance-position
Implemented: to_side() (and its land rule for free-standing pieces), inset() no-face stand, build_path width, beyond_of() by rectangles, the census, the ratchet, rule tests.
Validation: see the hand-over report.
Next action: land with a land bake from planes (bake/stale.py: code:planes, code:world).
Blockers / unverified: 554 E, 113001 W / 113726 (above); the 122 nested miniatures and 200 stair ways are not measured.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Position is right in all three (120965 cave mouth in the north cliff; 110774 and 11950 piece on the north side line). But in 110774 and 11950 the way in is a bare flat dark-grey slab strip lying along the north edge with bushes, a small standing stone and a signpost on it: it reads as a grey slab, not an entrance.

Look at: room 110774 north side (110774-close.png) and room 11950 north side (11950-close.png): the dark flat strip

Pictures:
- <storage>/ticket-shots/1116-m1115at/FIX.531/120965-play-north.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/120965-play-south.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/120965-overview.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/120965-close.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/110774-play-north.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/110774-play-south.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/110774-overview.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/110774-close.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/11950-play-north.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/11950-play-south.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/11950-overview.png
- <storage>/ticket-shots/1116-m1115at/FIX.531/11950-close.png

## Acceptance 2026-11-17: broken

The user's words (tools/accept.py, 2026-11-17-1543.json):

> Now there is no entrance piece, just black circle. And it doesn't even look that bad. Only lacks some cover from above and it would be a great entrance, really. But we need s better one here
