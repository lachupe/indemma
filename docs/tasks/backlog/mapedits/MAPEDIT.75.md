---
id: "MAPEDIT.75"
kind: "mapedit"
status: "done"
priority: "P0"
area: "geometry/presentation"
legacy_id: "MAPEDIT.75"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.75 — The High Pass over the Lower Pass (8290-8352, 8415, the Cascades): the links between the two jump north, the climbs drawn as plain walks, the stream's source in the wrong place

Request: the user, 2026-10-19 (the look at the planes-and-faces Misty block, mume3d-land), critical: "This part here is totally off.
Somehow all exits joining the lower part got heavily distorted. This 101449 connects to like 10 rooms north. This also got shifted.
According to room descs it's more of a climb up on a wall. Like these rooms up east up west -- they likely go straight up and on our map
it's a distorted plain connection. And this 8415 is the third connection. It also jumps north for like 10 rooms." Also: how the
mountains round the links are formed (the words say walls, cliffs); where the Cascades 8376/8375 get their water (on our map the river
down the valley joins north-west of 8352); 8303 hears the water from the south; 8433 a stream out of the rocks; 8432 boulders to the north
(a plain link on our map); 8429 should not be a miniature at all. "This means the map got shifted: either this part south for 10 rooms,
or the mountains north for like 10 rooms."

Rooms / stable keys (MMapper x,y; the drawn place where it differs):
- the lower branch, the Lower Pass road along the valley bottom: 8300 mume:10335322 (463,-58), 8301 mume:543206 (464,-58), 8302 (465,-58),
  8303 mume:921655 (466,-58), 8304 (467,-58), 8305 Road to the Lower Pass (467,-57), 101449 Trail to the High Pass mume:13057154 (466,-57),
  8352 Small Hill mume:3444974 (466,-56);
- the stream: 8433 Source of the Stream mume:431560 (466,-59), 8432 Small Dell mume:10488065 (465,-59), 8376 Cascades mume:9686603 (467,-59),
  8375 Cascades mume:14628789 (468,-59), 8374 Mountain Stream (468,-58), 8364 South of a Ford (469,-59), 8429 Rocky Plains mume:5867463 (467,-60),
  8428 Slope above a Stream (468,-60);
- the upper branch (the High Pass trail): 8349 Trail to the High Pass mume:15170683 (466,-55; drawn 465,-57), 8350 End of the Broken Trail
  mume:7637198 (464,-52; drawn about 6 north of 8349), 8347 Steep Path mume:391197 (464,-55), 8290 Steep Path mume:11851405 (463,-62),
  8295 Small Crossing mume:2983571 (463,-56; drawn 463,-54), 8298/8299 Sharp Bend mume:16765578 (463/464,-57; drawn -55);
- the third link: 8415 Narrow Canyon mume:16575716 (465,-65; drawn -64), 8414 The Mountainside (465,-64; drawn -63), 8309 In a Valley
  mume:13918016 (461,-65; drawn 461,-60: a hand position).

Found (2026-10-19, laptop session; MMapper's adra.xml and today's data/world, nothing changed):
- In MMapper the Lower Pass rooms sit where their exits say (all one step). The links up to the High Pass are long in MMapper itself:
  101449 up -> 8349 two north; 8349 up -> 8350 (-2,+3); 8347 south -> 8298 (-1,-2); 8347 west -> 8290 (-1,-7); 8290 north -> 8295 (0,+6)
  (8290 stands 6 south of where its only exit says); 8298 down -> 8300 one south; 8415 west -> 8309 (-4,0, a DOOR "crevice").
- Our layout moves some of them further: 8349 (-1,-2), 8295/8298/8299 two north, 8309 five north, 8414/8415 one north; drawn,
  8349 up -> 8350 is about six north, 8298 down -> 8300 three south, 8415 west -> 8309 (-4,+4).
- The words: the two are branches of one pass ("the mountain range that separates the upper and lower branches of the High Pass", 101449).
  The upper is a trail climbing west over Sharp Bend and Small Crossing to the High Pass (8294 "to the High Pass"; 8350 "the trail forces
  its way down the steep slope"; 8349 "cliffs to the north and the south look impassable"); the lower is the road along the valley bottom
  (8303 "you have now reached the bottom of the valley. To the north, a rather high cliff towers above you"; 8300 "the road climbs steadily
  up the southern mountain slope"). The up/down links (101449-8349, 8298-8300) are climbs up the valley's north wall, not walks across
  the land; 8376: "Northward there is a small cliff, above which runs a road"; 8429: "To the north there is a steep drop to a small
  stream"; 8432 "lies just below the level of the road", "two big boulders rise at the northern end of the dell"; 8309 "To the east a tall
  cliff blocks your way", 8415 "High, smooth cliffs ... squeeze through a crevice westwards".
- The stream: its source is 8433 ("a small stream bubbles out of a little hole in the rocks to the west. It runs along the road to the
  north"; 8303 "from the south ... the source of a small stream, flowing slowly along the road to the east"); it runs east through the
  Cascades 8376, 8375 (a hairpin) and north to 8374 Mountain Stream and the ford at 8364, "on its journey to the Anduin". No room says a
  river comes down the valley into it. The river that joins north-west of 8352 is the hand course RV.1 (data/overlays/rivers_hand.json,
  MAPEDIT.52: from the lake LK.1 at 452.5,-51.5 past the Waterfall Path, ending at 465.5,-55.3 "to the river that runs at 466,-55") --
  a course made on today's (shifted) layout; with MAPEDIT.74 (the Waterfall Path's rooms dislocated) it may be fed from the wrong side.
- 8429 Rocky Plains has no space or miniature entry of its own in the overlays (no `mume:5867463`): why it is drawn as one is to be found.

Which part MMapper shifted (2026-10-19, the user: "find out which part MMapper itself has shifted"; one-step compass links joined into
blocks over the whole map):
- the Lower Pass and the mountains north of the pass (8350, the Angmarian Trail) are ONE consistent block: 18,534 rooms, x 51..602,
  y -255..-22 (Eregion, the Old East Road, the Anduin Vale, Lorien's surroundings), drawn at MMapper's places; it is not what is off;
- the High Pass trail is an island of 67 rooms (x 447..464, y -59..-53: 8294-8299 trail, 8333/8334, 8338, 8345, 8469 ...), tied to the
  mainland only by climbs: north 8239 down -> 8206 and 8234 up -> 8215 (they want it 1-3 north), south through Sharp Bend 8298/8299 and
  8349 to the Lower Pass road (they want it where MMapper has it: its east end about a cell over the road, the words' climb up the valley's
  north wall); MAPEDIT.36 moved it 2 north (for the northern climbs), which stretched the southern ones (8298 down -> 8300 now 3 cells,
  8349 up -> 8350 about 6, the longest; no 10-cell link was found);
- the mountains south of the pass are an island of 34 rooms (x 455..463, y -69..-62: 8290, 8309, 8313/8314 ...), tied only to the High
  Pass (8290 north -> 8295 wants 5, 8313/8314 north -> 8334/8333 want 3) and through the crevice 8415 -> 8309 (4 cells west in MMapper;
  pandora_surface.json: "Pandora draws it long too"); MAPEDIT.35 put it 5 north (3 over the High Pass).
Proposal (for the user's choice): keep the mainland; the High Pass island 1 north instead of 2 (the northern climbs stay within a
cell), Sharp Bend and 8349 at MMapper's places, the climbs drawn as climbs (a face on the valley's north wall with its stair or
ladder); the south island 4 north (3 over the High Pass, as now).
Expected result: the High Pass trail and the Lower Pass road stand where their exits and words put them, one over the other on the
valley's north wall: the up/down links short climbs up a cliff (no long plain walks north), 8415 -> 8309 a crevice through a cliff,
8432 a dell under the road with two boulders at its north end, 8429 a plain room of rocks with a drop north to the stream, the stream
rising at 8433 and running east through the Cascades to the ford, RV.1 joining it only where the words allow (or ending elsewhere).

Edit / owned layer entries: data/overlays/spaces.json and the hand positions (8309, 8349, 8295/8298/8299, 8414/8415); either the High
Pass rooms south or the Lower Pass rooms north (a whole block moved, MMapper's own coordinates if the shift is MMapper's: then in MMapper);
data/overlays/rivers_hand.json RV.1 (its points are cells: they move with the block); readings for the cliff sides (rock/cliff
side_kinds on the valley's north wall); 8429's miniature (wherever it comes from).
Dependencies / unresolved choices: which part moves (the user: "either this part south for 10 rooms, or the mountains north for like 10
rooms"); MAPEDIT.74 (the Waterfall Path, the same valley) and MAPEDIT.52 (RV.1) first or together. Terrain: the land is made from the
positions at every bake (planes, faces, the water are all derived), so moving the block later only needs a rebake -- but every hand entry
given in cells (RV.1's points, LK.1, hand positions and sizes) must move with it; entries keyed by room (readings, side kinds) follow.
Applied (2026-10-19, branch mapedit/75-apply; the user: "Yes: keep the mainland; move the High Pass island 1 north instead of 2,
Sharp Bend and 8349 back to MMapper's places, the south island 4 north, and draw the climbs as climbs on the valley's north wall";
"the descriptions place a lot more rock and cliffs and mountains in that area"; "RV.1 sinks into the rock at the foot of the High
Pass wall and the spring at 8433 is where it comes out"):
- spaces.json: the High Pass island 1 north (59 rooms + 8247/8248, 111102/111103, 8343/8344, 8346/8347), the south island 4 north
  (31 rooms + the Steaming Lake cave), 8298/8299 and 8349 at MMapper's cells (8349 was west of 101449 by MAPEDIT.45 item 9);
  place_by_hand check 76 before and after (no new gap); found run: 5 placements follow the moved anchors (accepted on the bake);
- readings.json: 21 rooms' sides rock, 19 cliffs, from their words (the valley's north wall 8301-8303, 8374, 8376; 8294, 8349,
  8436, 8437, 8285, 8309, 8415 ...); readings_sides.json regenerated (main's copy was stale);
- rivers_hand.json: RV.1 ends at 461.5,-52.25 under the wall north of the trail (it sinks); RV.6 the spring of 8433 along its
  north edge into the Cascades 8376 (8433, 8303's words).
Baked on the desktop (the found inputs exported again, 3 story passes, --verify passes), the planes-and-faces tiles over the Misty
block on top; drawn climbs: 101449 up 8349 2 cells, 8300 up 8298 1, 8296 down 8299 2, 8349 up 8350 4 (was 6). Floors elsewhere: 72
of 20,316 rooms moved over 0.5 (at most 2.5). The world files are a look only (mume3d-mapedit75), not in the store.
Round 2 (the user, 2026-10-20, the look at the round-1 world: "The rest looks much better then before"; "8349 really bad place, at
least one west one south would be great. 8429 - not a miniature, just a room with storey room below. Or instance room, if needed.
8290 may pretty well be placed like north of 8298. 8346 should probably be an instance ... Just 8346 and one room to the south of
it."): 8349 at 465,-56; 8290 at 463,-56 under Small Crossing 8295; the perch space of 8429 and A Pit 95121 rejected, the pit at
467,-60,-1 straight under Rocky Plains; cave:hand:abandoned-hovel (8346 Abandoned Hovel, 8347 Steep Path) an instance, its portal
on Sharp Bend 8298's north side (the client's map also gives 8346 a west exit to 17900 Bend in the Path: a second way in); found:
the perch's placement gone. Baked on the desktop (fe02e236, --verify), the Misty tiles on top, installed in mume3d-mapedit75.
8349's climb up to 8350 is now 5 cells.
Status / next action / blockers: needs the user's look; then land the layers (and the found refresh by its writer).
Undo: the record only.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
