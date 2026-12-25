---
id: "FIX.1000"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "8e5511ecf13b 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1000 — 10037: the way up is drawn as a rock column with a timber slab and a plank frame floating in the air above it, from a record that reads hole although the room's words describe a massive rock with a steep face
## Goal and scope

The user, 2026-12-08, on `<storage>/fix969/redo/10037-side-90.png`: the way UP at room 10037 is drawn as a rock column with a timber slab on top and a thin plank frame FLOATING in the air above it, in an open field (no ceiling for a frame to sit in).

The record: the map (data/map/rooms/010.txt, room 10037) has `exit up` to 10353; the room's words describe "a massive blue rock juts up like a fortress through the ground... its face quite steep... lots of small holes burrowed in the ground here". The way is the climb of the rock (the diagnosis calls it a rope climb), but the record says kind `hole`, and the "holes burrowed in the ground" words read as a way down or no way at all: a reading of "holes" that made a hole way. To do:

1. Check the exit's direction and kind in the map and the reading against the room's words (is `hole` right for an up exit through a rock face?).
2. Find why an opening's frame is built with no ceiling to sit in, and why the rock column has no steps.
3. Make the climb of a rock face draw as what it is (a rock face with a way up), and never a frame in the air; the rule for every way up in open air.

Fact and owner: the kind of a way and its drawing, `vertical_ways` / the way records; the reading that names its kind (to be found: the words reading).

## Acceptance

- 10037's way up is drawn with nothing floating; a climb on a rock face reads as a climb.
- A rule: no opening's frame is drawn without a ceiling to hold it, on any map.

## Validation

The shots session's low side views of 10037 (north, east, west) after the fix; a rule test on the way records.

Named checks: a new test: test_no_frame_without_ceiling.py (to be written by the fix: no opening's frame is drawn without a ceiling to hold it, and a climb on a rock face draws as a rock face with a way up).

## Decisions and evidence

- Pictures: `<storage>/fix969/redo/10037-side-*.png`. Related: FIX.969 (its diagnosis: 10037 draws a rock column with a plank frame and no steps, the climb being a rope), FIX.795.

## Check 2026-12-17

Verdict: still real (both halves), not fixed here: the fix needs a design call (the Question below).

- Map: 10037 (data/map/rooms/010.txt) has `exit up` to 10353, a mossy boulder in the hills. Its words: "a massive
  blue rock juts up like a fortress through the ground ... its face quite steep ... lots of small holes burrowed in
  the ground here".
- Reading: the "holes burrowed" words name the up way's kind `hole`; the climb words do not match "its face quite
  steep", so no climb reading wins. "in the ground" is not read as a down word.
- Drawing: RoomWaysBuilder's climb/hole branch for a way up draws WayMouth.climbing_rope() hanging from the reach
  height (h - 0.05) whatever stands over it; in open air nothing holds it. That is the "frame in the air".

## Question

How should a climb up with nothing overhead be drawn, and how should 10037 read?

1. A rock face with a way up (holds and a worn path on the rock, no rope, no frame) for every climb/hole up with no
   ceiling over it; the rope stays only under a ceiling or an opening that holds it.
2. Read "its face quite steep" (and like steep-face words) as a climb, so 10037 is a climb; drawing unchanged.
3. Read "holes ... in the ground" as a down word, so it never names an up way's kind.

Recommendation: 1 and 3 together (the record's own words: "a rock face with a way up", "never a frame in the air",
"the rule for every way up in open air"); 2 is then not needed for the drawing. 1 changes what the player sees on
every open-air climb up, so it waits for the user's word.

## The user's answer 2026-12-17

> Rock face climb (Recommended)

Option text: "Every climb up with nothing overhead draws as a rock face with a way up, never a rope or frame in the air; and "in the
ground" counts as a word for a way down, not a hole up."

Recorded as [ADR 0426](../../../adr/archive/0426-rock-face-climb-under-open-sky.md) (revises no ADR; ADR 0408 stands).

## Fix 2026-12-17 (fix/1000-rock-face-climb-1217)

- Nothing overhead: WayMouth.open_air reads it from what the way leads into: the room and the far room are under the open
  sky and the far room has none of way_shapes.json `overhead_marks` (aloft, bridge, built, indoor, watch_platform,
  wall_top, earth_wall_top, house_inside, one_tree, house_model, deck_over).
- Look: WayMouth.rock_faced: a climb or hole up (way_shapes.json `open_air_faced`) with nothing overhead and no model of
  its own is drawn as a rock face with its holds (RoomWaysBuilder.Mesher.rock_face). A way into a local space (10037)
  draws that same face under its rim landing (PortalIcon.build_shaft_rim), with no rails. Trapdoors, ropes, rope
  ladders, ladders and trees keep their look.
- Words: "in the ground" is a down word in data/props/ways.json; the hole kind is `sided`, so a sentence naming only the
  other side never gives a hole. Read the same way by tools/found_gd/ways/room_ways.gd and bake/ways/kinds.py.
- Current world: the look changes on 50 holes up (of 66 under open sky; 16 lead into a bridge, a tree, a watchtower, a
  wall or a roofed room and keep their look), e.g. 10037, 1940, 2288, 4598, 6606, 8762. No climb changes: the 298 climbs
  up under open sky were already rock faces, and the 31 that lead into a structure keep what they had. The words change
  16 way kinds (7 hole to slope, 6 hole to trapdoor, 2 hole to tree, 1 slope to hole), e.g. 111377 up, 113650 down,
  114307 down, 118209 down. 10037's up stays `hole` (10353's crack sentence names it).
- Tests: tests/open_air_climb_smoke.gd (holds on the face in the room and on the rim, far-room rule on a made-up map),
  tests/way_kind_rules_smoke.gd, tests/test_way_kinds.py. The words need a bake (step 3l); the look does not.

### The 27 trapdoor, rope ladder and rope ways up under open sky: none changes

Each has something overhead, by its words or its far room, so none is a climb with nothing overhead:

- Trapdoor (a hatch is always in something overhead): 1055 (to Lethorien's Tree House), 114332 (a hatch in a tree
  platform), 11725 (a hideout inside a tree), 12533 (the middle of a bridge), 764 (On a Bridge), 13448 (a hatch in a
  dock walkway), 113315 and 113325 (Apple's Orchard, door-only), 105226 (a beehive), 105227 (Arcanum's Branch), 108329
  (a hideout), 119366 (a study room), 8062 (an entrance; the last four door-only, into roofed rooms).
- Rope ladder (hangs from a tree or platform): 1553 (up the tree to a tree house; ADR 0408 keeps it a rope ladder),
  111170 (into a golden tree-crown), 112240 (from a platform in a pine), 113466 (a beech tree's branches), 14424 (a
  watchtower), 17149 (silver boughs), 21570 (an elven home in a tree), 21890 (a light platform), 21894 (a grey flet),
  21920 (a flet), 21952 (a talan), 2734 (a huge tree's foliage).
- Rope: 114171 (a taut rope over a chasm, to "Upon an Old Rope"), 7316 (a well rope up to the well head).

## Handoff / resume (2026-12-10, fix/flying-doors)

On main 2da5f9ba54 (10037-a/b.png): the way up (end record way "hole", up, in an open field) still draws a rock column with a timber slab on
top. Drawer: RoomWaysBuilder "climb"/"hole" up and WayMouth.climbing_rope(), which hangs the rope from the reach h with nothing over it in open
air. Not a side door piece; not changed in fix/flying-doors. Next: the rule "a way up with no ceiling over it draws no piece that hangs from one"
at way.kind / way.mouth, and the reading of "hole" for this rock climb.

## Capture

Capture rooms: 10037
Look from the north at the rock face with the way up, then from the east.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: 10037-up and 10037-close still show the way up as a narrow rock column with a flat timber slab sitting on top of it in an open field, nothing over it, no steps; no massive blue rock with a steep face to climb (10037-play-north/-south show the same slab-topped column NE/SW of the figure).

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.1000/10037-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1000/10037-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1000/10037-up.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1000/10037-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1000/10037-close.png

## Fix 2026-12-19 (fix/1000-432-way-looks-1219, Laptop stabilization round 2)

Why the 12-18 pictures failed: 10037 up leads into a local space, so its look is PortalIcon.build_shaft_rim, not the room's
way. Its rock branch kept the timber-sized Landing slab (size + 1.4 square, at the reach height) and put the rock face under
it only size - 0.2 wide and 0.85 deep: the "narrow rock column with a flat timber slab on top". It also gave the
vertex-coloured face the landing's material, which darkened the rock a second time (near black).

- The rim of a rock-faced climb (WayMouth.rock_faced, or a climb) is now one Mesher.rock_mass: rock from below the ground
  up to the landing, under the whole landing, battered on three sides, chamfered and uneven, its flat top the landing,
  its steep front face carrying the holds. No slab, no piece in the air.
- Its material is WayMaterial.plain(tint, rock), as every vertex-coloured way piece; PortalIcon.KERB_ROCK had no other
  reader and is gone.
- Rule test: tests/open_air_climb_smoke.gd rim_checks: every piece of a rock-faced rim stands on the ground (its box
  starts at or below 0), and the rock is at least 3 m each way under the landing; 61 checks pass on the test machine.
- Pictures (test machine, branch b4b31ced9f): <storage>/ticket-shots/fix1000-432-1219/FIX_1000__10037-up.png, -east,
  -close (after); FIX_1000__10037-up-black-box.png (the first try, before the material change).
- Not changed: the dark faceted stone south-west of the figure at 10037 is not the way (the rim stands at the way's own
  anchor, north-east); it is likely the room's dressing for "a massive blue rock juts up". The words' blue tint is not read.
- Overlap: agy-ca70's FIX.1252 changes the same rim lines (face material); told them on the board. Whichever lands second
  keeps rock_mass and passes it FIX.1252's material choice.
- Hand-over: fix/1000-432-way-looks-1219 @ ddf5272e361990e4e373155ab263bb368a56198b; remote gate PASSED (4 of 4, no red
  beyond main's), handover_check ok; PLEASE LAND sent 2026-12-19. No bake needed.

## Verification 2026-12-20: failed

The landing 25fad6c0857a names it in a `Fixes:` trailer, but its rooms (10037) printed the same before and after the package (tools/room_changes.py show FIX.1000): an unchanged room cannot pass, so it is open again.

## UNCHANGED at 10037 investigated 2026-12-20

Disposition (b): the room print is blind to the change, not the landing. 10037 up (kind hole, under open sky, into the miniature space:upon-a-mossy-rock, front portal icon stair resolved to shaft) is drawn by PortalIcon.build_shaft_rim under the window's LocalSpaceRoot; tools/room_fingerprint.gd walks only the MapRoomView (its own way piece /Ground/Ascent/Pieces/Way is unchanged by this landing). Measured on the test machine: the 10037 room print is byte-identical on a2508980ca and 05ce5f4bd3, while the LocalSpaceRoot of space:upon-a-mossy-rock changes from Landing slab (3.4 m box at 4.4 m) + RockFace column (1.8 x 4.4 x 0.98) to one RockFace rock mass (4.8 x 4.8 x 4.5), the exact rock column with a timber slab the user named. Not (a): the 12-17 commit 286a948e82 (landed in land/bake1218c, tip 4f5aab19ae) made the rock face but kept the slab, which failed the 12-19 pictures. Next: FIX.1000 needs a picture verdict of 10037 on main (not a print); filed FIX.1313 for prints missing PortalIcon/space geometry. Side note for the verifier: three tree spaces entered upward (21382, 6109, 110881) also take the rock rim; worth a look whether a climb into tree branches should read as rock.

## Link 2026-12-20

The print gap is FIX.1313 (also linked from FIX.791). The coordinator is capturing pictures of the way on landed main for the verdict.

## Note 2026-12-20

Tree spaces 21382, 6109, 110881 also take the rock-mass rim since this landing; filed as FIX.1314 (Laptop stabilization, 2026-12-20).

## Verification 2026-12-20: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The five views show the northeast way to 10353 grounded as one rock, with the floating timber gone. The up and close views show a dark, flat-topped block. Small holds are visible along its edge in close-up, but the up and normal play views do not show a legible route up a steep rock face. The irregular southwest boulder is separate dressing.

Look at: Room 10037, eye height facing the northeast handhold face of the way to 10353, with the approach and top in frame.

Pictures:
- <storage>/ticket-shots/coordinator-fix1000-25fad6c085/FIX.1000/10037-play-north.png
- <storage>/ticket-shots/coordinator-fix1000-25fad6c085/FIX.1000/10037-play-south.png
- <storage>/ticket-shots/coordinator-fix1000-25fad6c085/FIX.1000/10037-up.png
- <storage>/ticket-shots/coordinator-fix1000-25fad6c085/FIX.1000/10037-overview.png
- <storage>/ticket-shots/coordinator-fix1000-25fad6c085/FIX.1000/10037-close.png

## Evidence check 2026-12-23 (Stabilize, Sonnet reviewer; read on main 53801977dd)

NOT-FIXED fix: 8e5511ecf1; check: open_air_climb_smoke why: verification 2026-12-20 failed: the views "do not show a legible route up a steep rock face" (dark flat-topped block). No later fix found. FIX.1314 (tree spaces taking the rock rim) is the side effect. not checked: newer pictures.

## Note 2026-12-23

Stage shots is right. The failed pictures of 2026-12-20 (16:34) show 25fad6c085; the landed 8e5511ecf1 was committed after them (17:43: a lit, uneven rock with readable ledges) and has not been pictured. So the 'no later fix found' of the evidence check of 2026-12-23 does not hold. Missing: new pictures of 10037 on main and a verdict, an independent review on the record, the question's section marked answered (the user answered on 2026-12-17).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
