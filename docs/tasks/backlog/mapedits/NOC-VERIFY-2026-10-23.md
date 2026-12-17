# NOC verification, 2026-10-23: do the Misty Mountains map edits still hold on main?

Checked headlessly against main `cd8e540d2` (data, tools and src identical to `cbad38a97`, which only adds a queue
doc). Records: MAPEDIT.35, 36, 45 (rounds 1-5), 52, 53, 55, 75. Nothing was changed (no map data, no code); nothing was
rendered or captured.

## How it was checked

On the Arch desktop in a worktree of its own (`~/mume/indemma-nocverify`; the play checkout and `indemma-tests` untouched):

- `tools/arrow_census.gd` over the whole map (29,991 rooms; 304 arrows): every room's laid-out cell, rectangle, storey,
  frame/space, height (`at` y, from the shipped layers and data/world/heights.json) and ways. Dump kept in
  `~/mume/storage/noc-verify/census.json` (desktop).
- `tools/space_dump.gd --all` (1,303 spaces, 16 stale, 0 warnings): spaces, anchors, Portals, sides.
- `tools/roof_census.gd --box=440,-70,470,-44`: roofs/lids in the block.
- `tools/place_by_hand.py check` on `noc_mapedit35`, `noc_mapedit38`, `noc_shift_mapedit36`, `mapedit49_bridge_ledge`:
  22 / 47 / 71 / 6 stale-or-unmet lines, all historical (the old specs' cells were replaced by later edits; not faults).
  `mapedit52_instances` (14) and `layout_batch` (45) crashed on float `watch` ids; run on integer copies (specs untouched).
  Their room positions equal today's cells except the instance rooms, which stand in their space's frame; the
  unmet lines are the instances' crossings. `check --drift` is not in this base's `place_by_hand.py` (it is only in
  the ThinkPad's uncommitted edit), so spec-vs-layer drift was compared by script instead.
- Headless smokes (all pass): `misty_block_ship_smoke`, `ways_ends_smoke`, `under_bridge_smoke`, `way_placement_smoke`,
  `first_person_smoke`, `bridge_arch_smoke`, `path_climbs_smoke`. Also read: data/world/heights.json (hand statements
  HS.*, `storeys_dropped`, `squeezed`, `unmet`), data/world/planes_faces.json (`failed: []`), the overlay layers.

Reading the lines: **holds** = main draws what the record says; **differs** = main has something else (what); **look** =
cannot be told headlessly (the user's eye). Cells: `(x,y)`, a half is the half of that cell. Heights are the shipped
floor heights (storey = 4.6).

## Summary per record

| Record | Holds | Differs | Look | Verdict |
|---|---|---|---|---|
| MAPEDIT.35 | A, B, C, E, 19 C (via 53) | D replaced by 75 r2; the 8347-8290 tunnel was never done | peak 8560, the valley paths | could close after the user's look |
| MAPEDIT.36 | the hints, the shift, the edges | 8234/8215 and 8239/8206 meet corner to corner (75 moved the island 1 north, not 2); 8490 beside 8492, not under | the squeezes | could close after the user's look |
| MAPEDIT.45 | r1, r2 (most), r3, r4 (most), r5 1, 2, 4, 5, 7, 9, 11, 13 | **r5 #8: the Crude Camp is still roofed**; r2 #5: 8216 is a half cell; r5 #10: 8194 is not under the deck (RV.2 water strip instead); r5 #3 numbers moved | bridge, camp, summit 116257, hole at 123123, FPS gorge | **keep open**: #8 needs a data edit |
| MAPEDIT.52 | A, C, B (8487, 8488), river RV.1 (shortened by 75) | 8489 is a half cell (shares with 8490, MAPEDIT.57); 8260 is 124.5, not 118.5 (user's review 20, HS.20) | lake, valley river | could close after the look, texts accepted |
| MAPEDIT.53 | all (cells, sizes, heights, HS.2-4 held) | none | the climb's steps and the top room | could close after the look |
| MAPEDIT.55 | all six NOC-block instances, 8463/8468, 8624 | none | none | could close |
| MAPEDIT.75 | cells, climbs, cliffs (21 rooms), RV.1/RV.6, 8429/95121, 8349, 8290 | 8346 hovel is hidden with no portal (the user's later word, 2026-10-20), not "a portal on 8298 north" | the stream, the climbs on the wall | could close after the look |

## Arrow census (box x 440-470, y -75 to -44)

| way kind | MAPEDIT.35's end figures | main now |
|---|---|---|
| touch | 1004 | 961 (46 more are `crossing`, rooms moved into instances since) |
| maze | 6 | 6 |
| path | 3 | 3 |
| arrow | 17 | **9** |

The nine arrow ways: 8289 east to 8290; 8309 east to 8415 and 8415 west to 8309 (the crevice, a DOOR); 8349 up to
8350 and 8350 down to 8349 (5 cells); and four of the tree perch 22735 In a Tree (468,-61, storey 1) to 8428, 8426,
8366, 8419 (a roof-top room, in none of these records). In the box (448,-66)-(466,-44): 5 arrows, 2 paths, 6 mazes.
The lake arrow of MAPEDIT.36 (8489 to 8490) is gone (they touch). Overlaps in the box: only the camp miniature
inside 8211's cell and the cabin's cellar 109568 under 109566 (neither in these records).

Compass ways in the box more than a storey apart: 53 of 374 (8 over two storeys); MAPEDIT.45 counted 155 before round 5.
The largest: 8256-8257 15.1 (the east step MAPEDIT.52 left as "the user's next look"), 8336-8337 14.1, 8551-8569 12.0,
8287-8313 11.8, 8257-8274 11.6, 8312-8332 11.3.

## MAPEDIT.35 (2026-10-16)

- A. 8559 and 8560 the east and west halves of (457,-47), west of 8501 (458,-47): **holds** (8559 east half 73.4, 8560
  west half 87.2, peak over it; 8499/8503/8536 around as stated). The peak's look: look.
- B. 8764 beside 8762: **holds** (8764 (453,-57), 8762 (454,-57); 8765 and the gully one east and one north, 8775/8774 beside).
- C. The valley zone three north: **holds** (8314 (456,-58) touches 8333 (456,-57); 8313 (457,-58) touches 8334 (457,-57);
  8313-8334 is a touch, no maze way). 8289 the south half of 8343's cell (462,-58): **holds**.
  The Hut a miniature in the cell west of 8344: **differs, replaced** by MAPEDIT.45 r5 #2 / 58 L17: an instance
  (`space:inside-the-hut`, 17787-17790 in its own frame) with a Portal west of 8344 (see 45 r5 #2).
- D. 8290 a ledge a storey under 8298: **differs, superseded by 75 round 2**: 8290 is at (463,-56) one cell north of 8298
  (463,-57), south of 8295 (463,-55), a way north to 8295 by touch. 8347 - 8290 as a tunnel: never done; 8347 now sits
  in the hovel instance (8346, 8347; 8347 west to 8290 is a crossing).
- E. 8289 with its zone: **holds** (8289 the south half of (462,-58); 8288 touches it; its way east to 8290 is the
  one arrow of this record).
- MAPEDIT.19 C (the climb): superseded by 53; see there.
- Census "touch 1004, maze 6, path 3, arrow 17": maze and path hold, arrows now 9 (above).
- Lost in a Blizzard (patch:mume:778446) a Portal north of 8640: **holds** (`space:lost-in-a-blizzard`, 8640 north,
  entrance 77002).

## MAPEDIT.36 (2026-10-16)

- 8462 squeezed into the south half of 8459's cell: **holds** (8459 north half, 8462 south half of (450,-50)).
- 8490 "right below 8492": **differs, by later records** (45 r1 #6): 8490 is the north half of (450,-51) with the lake
  8489 the south half, 8492 the east half of (449,-51); 8490 up to 8492 is a touch with a DOOR flag, 24 higher (100.8
  against 76.6). 8491 (the secret cave, its own space `space:under-the-mountain`, Portal north of 8490) is as 45 says.
- 8482/8483, 8484/8485, 8470/8471, 8469/8468 halves, 8486 with the lake: **superseded by MAPEDIT.52** (instances); see 52.
- 8478 and 8479 halves of (456,-51), west of 8477 (457,-51): **holds**; "up": 8478 91.1, 8479 94.9 over 8477 76.8.
- 8463: superseded by 55 (in the waterfall instance). 111100: **holds** as an instance
  (`space:entrance-to-a-cave`, Portal east of 8464; MAPEDIT.74).
- A Crude Camp 8236 and 8216 halves: superseded by 45 (camp a miniature in 8211's cell). 8216 today is still a half (see 45 r2 #5).
- The broken trail one north, squeezed: **holds** (8441 south half, 8442 north half of (460,-51); 8437 half; 8436, 8440 whole;
  8438 gone to the Goblin-town instance). The cell west of At the Wolf Gate 8345 (462,-53), (461,-53): **holds**, empty.
- 8413 the south half of 8416's cell (466,-63): **holds** (8416 north half).
- The big shift two north: **differs in extent, by 75**: the High Pass island was moved back one north (the record's
  edge cases: 8234 (447,-56) and 8215 (446,-55) meet corner to corner, 8239 (448,-53) and its way down 8206 (447,-52) too;
  8298 down to 8300 is a touch, one cell). 8300 not moved, 8414/8415 one north ((465,-63), (465,-64)): **holds**.
- Census "touch 1001, crossing 25, path 5, arrow 16": see the table above.

## MAPEDIT.45 (2026-10-16)

### Round 1 (items 1-12) as processed on 2026-10-16 and corrected in rounds 3-5

1. Bridge 8088, the river under it: **partly differs** (rounds 4-5 and MAPEDIT.49 replaced the plan). Today 8088 (439,-52);
   8087 W bank 110.3, 8199 E bank 115.75, deck floor 114.63; 8080 (439,-51) south to 8194 (439,-53) is a `path` (no arrow);
   8194 stands south of the bridge, **not under the deck**; the water under the deck is the hand course RV.2
   (439.25,-52.95 to -51.05, MAPEDIT.49) and 8195 two cells wide (439.5-441.5) meets 8196 with no gap. Ledge 8207: the west
   half of the bridge's cell (storey 0, 111.6, HS.9 held: deck 3.0 over it). Drawn water under the bridge: look.
2. 8220 at (446,-58) by 8219 (446,-57), its way west to 8221 (445,-58) whole cell: **holds**.
3. The climb 8264-116257: **superseded by MAPEDIT.53** (see there).
4. Panel text of At the Top: FIX.225, not geometry; not rechecked here (a panel check).
5. A Crude Camp 8236 a miniature in 8211's cell, entered from 8211's east side: **holds** (`space:a-crude-camp`, display
   miniature by hand, Portal `8211 east`). 8216 back to the whole cell (448,-53): **differs**: 8216 is the west half
   (447.5-448.0); 8239 shares the cell (see r5 #5).
6. 8258-8260 whole cells at the trail's level: **holds** ((450..452,-53); 122.8, 120.0, 124.5 against 8254 120.6, 8255 118.8).
   Lake 8487-8489 low and whole cells further north: **holds in height** (all 76.1, 40 under the trail, no longer the
   63.9-65.1 of the round-3 bake; 52's LK.1 raised it); 8487, 8488 whole cells at (451..452,-51); 8489 half (see 52).
   8490: as the record says, not in the cave space; the shore under 8492 (see 36).
7. 9217 on 9216's west side: **holds** (9216 (439,-85), 9217 (438,-85), both in `space:goblin-town`, touching).
8. 8350 the whole cell (464,-51), meeting 8436 (463,-51) in full: **holds** (a touch); drawn open: look. The cell west of
   8345 is free.
9. 8349: **superseded by MAPEDIT.75 round 2**: 8349 at (465,-56) (one west, one south of MMapper's (466,-55)), down to
   101449 (466,-57) a touch, up to 8350 an arrow, 5 cells.
10. The Hut a portal: **holds** (Portal `8344 west` at (461,-57); lid only inside the hut's own frame, roof census). The
    Animal Pen sky open: **holds** (readings.json sky open; census sky open, no lid).
11. Slag pit 101262 open: **cannot check drawn; the code step exists**. `ways_ends_smoke` passes, including its check
    that 101262 is built with a Mouth standing on the land (stones within 0.6 of the land) and no buried descent; its
    cell holds 44.0 (8283 43.8, 8280 54.3, 109561 49.6). Look: 101262.
12. 8306 the south half of 8293's cell: **holds** ((459,-57); 43.9 and 43.4); the pond prop: **holds** (readings_props
    `pool` "below the spring"). No stream leaving: the stream RV.6 belongs to 8433, not 8306.

### Round 3 and 4 (the user's look, 2026-10-16)

- 8195 "a cell and a half": **superseded** (2 wide since 2026-10-18, above). Deck at its banks: see r5 #3.
- 8237, 8238, 8239 a storey up: **superseded by r5 #5**. 8223 and its zone one west, 8221 and 8222 whole: **holds**
  (8221 (445,-58), 8222 (444,-58), 8223 (445,-59)). Hut hidden: superseded by r5 #2.
- A Crude Camp roofed by its words: **kept, but r5 #8 asks to undo it: see there**.

### Round 5 (collected; the follow-ups took the leftovers)

1. Hidden Valley 8348 its own instance, a door on 8301's north side: **holds** (`space:hidden-valley-2`, Portal `8301 north`,
   8348 (465,-57)).
2. The Hut portal, no lid outside its frame: **holds** (roof census: lids only for the hut's own frame, the abandoned cabin
   109566/7 and the camp).
3. The bridge deck against its banks: **differs / look**. Deck 114.63 against 8087 110.3 (4.3 under) and 8199 115.75 (1.1
   over). The test it named (`world_surface_smoke`) no longer exists; `under_bridge_smoke` passes but covers the Nen-i-Sul
   bridge. Look: 8088 from 8087 and 8199.
4. The waterfall rooms 8468-8471 in one instance entered from 8274: **holds, extended by MAPEDIT.52** (`space:the-waterfall-path`
   holds 8463, 8464, 8466-8471; Portal `8278 north`, entrance 8466; 8471 south to 8274 is a crossing). The valley's river
   and fall: the data is there (RV.1 starts at the lake outflow (452.5,-51.5) and runs east along y -52.25, now ending at
   (461.5,-52.25)); the drawn water and fall: look.
5. 8237, 8238, 8239 back on the ground storey, no hand elevation: **holds in effect, by the bake**. The census puts all
   three on storey 0 with elevation 0 (126.5, 128.1, 131.6; 8254 120.6, 8258 122.8, 8206 126.1) because data/world/heights.json
   drops their storey (`storeys_dropped`, `was: 1`) and squeezes 8239 with 8216 in (448,-53). **But the stale hand lines
   are still in data/overlays/layout_hand.json**: 8237/8238/8239 `at ... z 1`, `elevation` 5.2 and 8.2 (round 4). Harmless
   today; a rebake without the drop would bring the storey back. One heights statement is unmet: 8206 up 8239 needs 8.2,
   got 7.56.
6. At the Top 116257 flat summit: **cannot check headlessly**. The tilted plates of FEAT.52 B are gone with the
   planes-and-faces stage (`planes_faces.json` `failed: []`); 116257's sides are all `C` in heights.json, floor 146.5, whole
   cell. Look: 116257, and the other tops (8220 157, 8223 158, 8231 154.5, 8250 121).
7. 8483, 8484, 8485 whole cells in a line: **holds** ((453,-52), (453,-53), (453,-54) in `space:the-cliff-trail`, 8485 the
   south end). The headless eye-reach test for every half-cell room was not found as a test (`first_person_smoke`
   passes but does not cover these rooms). Look: 8483, 8484 in first person.
8. A Crude Camp: take the hand sky out, back to the open miniature: **differs, not done**. data/overlays/readings.json
   still has `mume:9199278` with `"sky": "roofed"` (hand, round 4), and the roof census gives 8236 `sky: roofed`, `lid: 8236`,
   `encloses: true`. The miniature itself (item 5 of round 2) stands. The edit is one line; the user to confirm.
9. The Ledge 8207 on the ground storey: **holds** (storey 0). Its cell differs from the text (north half of (439,-53)):
   MAPEDIT.49 put it in the west half of the bridge's cell (438.5-439, -52), and 8195 east of 8194.
10. 8195 at (440,-53), a water strip under the deck: **holds in data** (8195 (439.5-441.5,-53); RV.2 runs north through the
    bridge cell from 8194 to 8080; 8194 on its own cell south of the bridge, not two cells deep). Drawn: look.
11. The climb in three cell spaces: **superseded by MAPEDIT.53**, which holds.
12. The hole by Steep Trail 123123: **cannot check headlessly**; no hole test exists in the tree. 123123 (447,-42) 127.7,
    123122 123.8, 8604 132.4. Look: 123123, 8657.
13. Zaugurz entrance at 8604: **holds** (`space:the-zaugurz-outpost` anchored 8604 east, Portal model, entrance 17927; 8604 is at
    (448,-42), east of 123123); the drawn door: look.

## MAPEDIT.52 (front matter still `open`)

- A. The cliff trail, one instance: **holds** (`space:the-cliff-trail`: 8486, 8483, 8484, 8485 at (452,-52), (453,-52),
  (453,-53), (453,-54); Portal on 8487's north side, entrance 8486; 8482 whole cell (453,-51)).
- B. 8487, 8488 whole cells: **holds** ((452,-51), (451,-51)). 8489 whole cell: **differs**: 8489 is the south half of
  (450,-51) and 8490 the north half (MAPEDIT.57 L10, the user 2026-10-17, written after this record).
- C. The waterfall path, one instance: **holds** (8466, 8464, 8467, 8469, 8470, 8471 and by 55 8463, 8468).
- The river: **differs by later record**: RV.1 now ends at (461.5,-52.25), sinking under the High Pass wall (MAPEDIT.75);
  RV.6 is the spring of 8433.
- The peak 8260 "at 118.5": **differs, by the user's later review 20**: 8260 124.5 (HS.20, held), 8259 120 (HS.21); the
  118.5 pin is still in terrain_facts_hand.json but superseded. The 8256-8257 east step is now 15.1 (the record's "next look").

## MAPEDIT.53

All of it **holds**: 8264 and 116255 halves of (445,-51) (west, east); 116256 the whole (446,-51); 116257 the whole (447,-51)
(the first correction's empty summit cell and LH.1 are gone, as the second correction says). Heights 101.0, 106.25,
127.0, 146.5 (the table: 100.94, 106.31, 127.0, 146.5); the rises 5.25, 20.75, 19.5 (the biggest between the top, third
and second rooms); HS.2, HS.3, HS.4, HS.23, HS.24 held in heights.json. Ways: 8264 up 116255 touch; the two upper
ways are CLIMB, no arrows. Look: the steps and the top room.

## MAPEDIT.55 (the block's instances)

- The tunnel run: **holds** (`space:the-tunnel-under-trail-end`: 8624, 8625, 8626, 8627, 116218, 116219; Portal north of 8623
  is `none`, the anchor 123122; 8624 is in it as 2026-10-18 says; 8624 south to 8623 is a crossing into the outpost).
- The glacier: **holds** (`space:the-glacier`: 8584, 8585, 8593, 8597, 8598, 8600, 8660; anchor 8659 east, entrance 8660).
- Dank Grotto, Smelly Cavern: **holds** (`space:a-dank-grotto`: 16244-16246, anchor 16243; `space:in-a-cramped-tunnel`: 16354,
  16355, anchor 16356). Both lie far from the Misty block (x 380-390, y -153 to -161).
- 8463 and 8468 in the waterfall instance: **holds**.

## MAPEDIT.75 (2026-10-19, round 2 2026-10-20)

- The High Pass island 1 north; Sharp Bend 8298/8299 and 8349 at MMapper's cells: **holds** (8298 (463,-57), 8299 (464,-57); 8349
  is at (465,-56) by round 2).
- The south island 4 north: **holds** (8309 (461,-61) against MMapper (461,-65)).
- Climbs as climbs: **holds** (8300 up 8298 is 1 cell; 8296 down 8299 is 2; 8349 up 8350 is 5; 101449 up 8349 is now a
  diagonal touch since round 2). The cliffs: **holds** (21 rooms with rock/cliff sides from MAPEDIT.75 in readings.json,
  among them 8301-8303, 8374, 8376, 8294, 8349, 8436, 8437, 8285, 8309, 8415). Drawn: look.
- The stream: **holds in data** (RV.6 from (465.6,-58.7) along 8433's north edge to 8376; RV.1 ends at (461.5,-52.25)).
- 8429 no miniature: **holds** (in no space); the pit 95121 straight under it at (467,-60,-1); the perch rejected.
- 8290 at (463,-56) under 8295: **holds**. 8346 the hovel instance: **holds, differs in the portal**: `space:abandoned-hovel`
  (8346, 8347) is `hidden` with no portal (the user, 2026-10-20: the exit "is only confusing"), not a Portal on 8298's
  north side; no map way leads in (8346 west to 17900 is a DOOR crossing). Look: whether the user still wants it so.

## The user's look list (room numbers to walk to)

1. 8264 -> 116255 -> 116256 -> 116257: the steps, the flat top at 146.5 (53, 45 r5 #6, #11).
2. 8483, 8484 in first person: the gorge (8483-8485); 8486 at the cliff trail's door under 8487 (45 r5 #7, 52 A).
3. 8469, 8470, 8471, 8466, 8464 and the valley between the trails at y -52, x 453-461: the river and the fall (45 r5 #4, 52).
4. 8236 and 8211: the camp is still roofed (45 r5 #8); say whether to take the hand sky out.
5. 8237, 8238, 8239, 8254, 8258, 8216: the stairs and triangle complaint, the shared (448,-53) (45 r5 #5).
6. 8088, 8087, 8199, 8080, 8194, 8195, 8207: deck against the banks, water under the bridge (45 r1 #1, r5 #3, #9, #10).
7. 123123, 8657, 8604: the hole in the terrain and the Zaugurz door (45 r5 #12, #13).
8. 101262: the slag pit open from above (45 r2 #11).
9. 8350, 8436: the way east reads open (45 r2 #8). 8349, 101449: the down step (45 r2 #9, 75).
10. 8344 west: the Hut door; 8343 pen without a roof; 8289, 8290, 8298, 8347, 8346 (hidden hovel) (35, 45, 75).
11. 8301, 8302, 8303, 8348: the valley's north wall as cliffs and the Hidden Valley door; 8433, 8376: the stream (75).
12. 8559, 8560 at 8501: the peak (35 A). 8764, 8762: the gully beside (35 B). 8313, 8314, 8333, 8334: the paths now meeting (35 C).
13. 8487, 8488, 8489, 8490, 8491, 8492: the lake low in its cells, the shore, the cave (45 r1 #6, 52 B).
14. 8256, 8257, 8274: the 15-high east step (52).
15. 8306, 8293: the spring and pond (45 r2 #12). 8429, 95121: the pit under the plain (75). 9216, 9217 (Goblin-town) (45 r2 #7).
16. 8415 -> 8309: the crevice (arrow, DOOR) (36, 75).

## Findings that need a decision (nothing changed here)

- **45 r5 #8**: the Crude Camp's `sky: roofed` in readings.json (one entry, `mume:9199278`) is still there.
- **45 r5 #5**: the stale hand lines (z 1, elevation 5.2 / 8.2) of 8237-8239 in layout_hand.json; the bake drops them.
- 8216 shares (448,-53) with 8239 because of that squeeze; 45 r2 #5 asked for the whole cell.
- 8489 half cell, 8260 at 124.5 (HS.20): record texts of 52 are older than the lines that changed them.
- 4 arrows leave the tree perch 22735 (not in these records).
- MAPEDIT.52's front matter says `open`; its own status line says the user's eye is pending.

## Answer

2026-12-11.

- This is a headless verification report from 2026-10-23, not a player request: it asks whether the Misty Mountains map edits (MAPEDIT.35, 36, 45, 52, 53, 55, 75) still hold on main.
- All seven records are now status done (task_index find). Its one "keep open" finding, 45 r5 #8 (A Crude Camp 8236, mume:9199278, `sky: roofed` in data/overlays/readings.json), is a deliberate hand reading from MAPEDIT.45 round 4, "roofed, as its words say"; it is not a fault to fix.
- Its other findings (stale hand lines of 8237-8239, 8489 half cell, 8260 at 124.5) are listed as record-text drift, "nothing changed here", and were absorbed by later landings.
- I did not re-run the verification: it needs the headless census tools and a bake, which this pass does not run. The report stays as evidence.
- This file has no front matter or ID, so task_index cannot set its status; it can be treated as superseded by the seven records above.
