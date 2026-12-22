---
id: "MAPEDIT.77"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.77"
owner: "unassigned"
closed: "2026-11-20"
---

# MAPEDIT.77 — The Festering Lake and Durin's Gate: 14974 sealed north, every down to one underwater instance, the West-gate a sign on the cliff, the Moria walls and the Goats Trail moved west onto their neighbours

Request: the user, 2026-10-20: "14974: 1n is a wall, its sealed. All downs should lead to one instance - the underwater rooms
instance. 14967, east of it is the moria west gate, it should get a special handling - just a 'sign' on the wall. The well known
sign. For that rooms 14969 and then 14968, 14963, 14738, 14737, 14740 and consequently all rooms to the east all need to move west
and connect straight to their actual western neighbours. Above moria gate this might require a gap with artificial pathway, likely
between 14963 and 14738."

Rooms / stable keys (MMapper x,y from adra.xml; north is y+1):
- the lake: 14974 The Festering Lake (359,-159, no server id), 14973 mume:7466627 (360,-159), 14743 (359,-160, no server id),
  14742 mume:13103809 (360,-160), 14741 mume:7424127 (361,-160); the dry strip 14965 mume:6589577 (361,-159), 14966 mume:4148099
  (362,-159); 116235 Top of the Stairfalls mume:4377049 (358,-159), 14975 Base of Stairfalls mume:10270256 (359,-158);
- under the water: 103969 Underwater in the Festering Lake mume:12187448 (360,-161), 103988 Dark Tranquility mume:11753316 (360,-162),
  103989 Turbulent Sludge (363,-165), 103996 and 104064 (unnamed, unmapped exits);
- the gate: 14967 Under a Grey Stone Cliff mume:1399634 (362,-160); its east exit is the hidden DOOR to 34357 Inside Durin's Gate
  mume:14605767 (Moria, the patch `patch:mume:1399634`);
- the cliff top and the trail: 14969 The Top of Moria Walls mume:13153681 (362,-157), 14968 mume:5199217 (365,-159), 14963
  mume:7924189 (365,-160), 14738 The Goats Trail mume:10452346 (365,-161), 14737 A Rocky Ledge mume:7104617 (364,-161), 14740
  Mountainous Terrain mume:10310799 (364,-162); east of them 14739 The Goats Trail mume:624115 (365,-162), 14958 The Snow Line
  mume:12917731 (366,-162), 14959 Icy Trail mume:16021034, 14960 Icy Ledge mume:11270315, 14961 Rimy Cave mume:2107593,
  14962 Storage Room mume:744952 (367..370,-162);
- the western neighbours: 14970 Ridge above a Stagnant Lake mume:15371212 (361,-157), 14979 Mountainous Terrain mume:16744523
  (359,-162), 14736 A Scree Slope mume:917080 (359,-161).

Found (2026-10-20, from MMapper's adra.xml and that day's mume3d main; nothing changed yet):
- 14974 has exits south, east, west only; its north cell is 14975 Base of Stairfalls (the Sirannon below the falls). The request:
  a wall there, nothing drawn open between the lake and the stream.
- Downs: 14973, 14743, 14742 and 14741 all go down to 103969; 103969 up -> 14741, south -> 103988, 103988 down -> 103989, whose
  exits are unmapped (103996, 104064 too). No space or miniature entry for these rooms in the overlays yet (no `mume:12187448`).
  The request: one underwater instance holding these rooms, every lake down leading into it.
- The gate: found.json draws `patch:mume:1399634` (Moria, 284 rooms joined only by this door) as a portal with a cave icon at
  (363,-160) east of 14967. 14967's words: "the smooth grey cliffs rise from the water of the lake ... The cliffside to the east is
  smooth and unbroken by any seam or crack"; "A pair of tall, slender holly trees stand by the grey walls". The request: no cave
  or portal piece, the well-known sign of the Doors of Durin drawn on the smooth cliff east of 14967 (the holly trees beside it),
  the door still the way into the Moria instance.
- The cliff top stands east of where its exits say: 14969 (362,-157) south -> 14968 (365,-159) is (+3,-2); 14968 south -> 14963 one
  south; 14963 south -> 14738 (CLIMB) one south; 14738 west -> 14737 one west; 14737 south -> 14740; 14740 west -> 14979 (359,-162)
  is five west; 14740 east -> 14739; 14739 up -> 14958 and the climb east to the Rimy Cave. 14970 east -> 14969 is already one step.
- The words: 14963 "The wide area atop the cliffs over Durin's Gate narrows quickly to the south. Directly below is the cirque";
  14968 "To the west there is an abrupt drop of several hundred feet. At the foot of the cliff is a narrow strip of dry land";
  14969 "the top of a steep cliff that forms the eastern end of a round valley"; 14738 "To the north, this narrow trail descends to
  a relatively wide ledge"; 14737 "To the west the ledge quickly peters out".
- What the move means in cells (to be confirmed when applied): 14968 three west to (362,-159) and 14963 to (362,-160), the top of
  the cliff straight above 14966 and the gate 14967 (the words put them above the gate, so at the cliff's top, not on the strip);
  14740 four west to (360,-162) beside 14979, so 14737 (360,-161), 14738 (361,-161), 14739 (361,-162), 14958..14962 four west too.
  The two parts differ by one cell: between 14963 and 14738 (a CLIMB) a short drawn pathway down the narrowing shelf, as the user
  suggests. 14738/14737 then stand over the cells of 103969/103988, which are underwater rooms inside their own instance, so they
  should not collide once the instance exists; check 14741's and 14742's south sides against the trail.

Expected result: 14974 walled to the north; the lake's downs all into one underwater instance; east of 14967 a smooth grey cliff
with the Doors of Durin sign (no cave arch, no portal block); the Moria walls 14969-14963 one straight line south from 14969 above
the gate; the Goats Trail, the ledge and the climb to the Rimy Cave moved west so 14740 meets 14979, with one drawn pathway
between 14963 and 14738; no arrows left among these rooms.

Provenance / undo: hand overlay entries citing this ticket (positions with the MMapper value kept as origin note; the instance and
the sign as their own entries), each removable on its own.

Acceptance: the exits named above draw as one-step links (the CLIMB 14963 - 14738 as the drawn pathway); the underwater rooms
are entered only by the lake's downs; the user's look at the gate.

**2026-10-24 audit:** split: (a) 14974 sealed north and (d) the Moria walls/Goats Trail west are plain map edits; (b) the underwater place is a space with Portals (FEAT.105); (c) the West-gate sign on the cliff becomes a notable-place model.

**2026-10-24 map-edit pack (branch mapedit/pack-2026-10-24):** (a), (b) and the west part of (d) written in
data/overlays/layout_hand.json by tools/place_by_hand/mapedit77_festering_lake.json (undo: drop its lines). Per cell,
in the request's words ("move west and connect straight to their actual western neighbours"; MMapper cells, north y+1):

| room | from | to | why |
|---|---|---|---|
| 14740 Mountainous Terrain | (364,-162) | (360,-162) | its way west meets 14979 (359,-162) one step (was five) |
| 14737 A Rocky Ledge | (364,-161) | (360,-161) | north of 14740 (its way south) |
| 14738 The Goats Trail | (365,-161) | (361,-161) | east of 14737 (its way west) |
| 14739 The Goats Trail | (365,-162) | (361,-162) | south of 14738, east of 14740 |
| 14958, 14959, 14960 | (366..368,-162) | (362..364,-162) | "consequently all rooms to the east"; the Rimy Cave (14961, 14962) follows its front room 14960 |

(a) 14974 `boundaries` north rock (it has no way north). (b) space:underwater-in-the-festering-lake, an instance of
103969, 103988, 103989, main way 14741 down; the downs of 14742, 14743, 14973 are its other Portals (space_dump). The
unnamed 103996, 104064 join nothing mapped and stay out. Left, not plain edits: (c) the Doors of Durin sign (a
notable-place model; the Moria portal piece stands on (363,-160) east of the gate, space:moria is a Pandora space), and
the cliff top 14968/14963 (they would stand on that portal cell or on the strip; wait for (c)). Until then 14963 south
(CLIMB) to 14738 is the gap the user foresaw, four cells; 14969-14968 as before. Proofs (storage/tmp/mapedit-pack):
space_dump --all 16 differences, all these rooms and the two spaces; --walker 8, the instance's crossings;
room_fingerprint only the rooms round them. Needs a release bake (new sides, rooms moved on the land).

**2026-10-24 map-edit pack, part (c) built (the user, 2026-10-24: "Lets just add a grayed out sort of "picture" on the
wall for now? I can find the special lines which may then enlighted the image accordingly later"):**
- data/overlays/layout_hand.json: 14967 `door_looks` east "inlay" and `boundaries` east rock (spec
  tools/place_by_hand/mapedit77_festering_lake.json); space:moria's Portal "mume:1399634 east" look "none" (no cave model
  at the West-gate; a hand key with its evidence).
- Code: a new outdoor door look "inlay" (OverlaySchema.DOOR_LOOKS; MapPresentation.inlaid_door(), local_boundary(): the
  hidden door is built as that face whatever Discovery found, and not opened onto the space's portal; RoomDoors.build_doorway()
  calls InlayDoor.build(), no label over it). src/runtime/rooms/inlay_door.gd: a smooth grey stone face across the side and on it
  thin faint lines, src/runtime/world/shaders/inlay_lines.gdshader with an instance uniform `glow` 0..1 (0 by default; InlayDoor.set_glow()); readings_sides.json rebuilt (its fence gate on 14967 east from the door name "gate" gone under the hand side).
  tests/inlay_door_smoke.gd.
- The picture is our OWN simple line design (an arch on two pillars, a tree by each, a crown under seven stars, an
  eight-rayed star in the middle), drawn from strokes in code; not Tolkien's drawing nor any image of it online (the
  Tolkien Estate's copyright).
- The later trigger (the word said in Sindarin, moonlight): FEAT.112 (renumbered from a branch-local 109, then 110; the Pandora retirement and the player bodies hold those).
- Look (off screen, storage/tmp/mapedit-pack/mapedit77c-gate-eyes.png, -above.png, before: gate-before/): from 14967 looking
  east the faint picture reads on a smooth face, no cave arch. From above the face stands as a block on the flat apron the
  old portal left (363,-160): the land there is the bake's; after the release bake look again, and if the cliff does not
  rise behind the face, a hand land/height entry for that cell is the follow-up.
- Still left: the cliff top 14968/14963 (listed; the user's decision with the gate cell now free of the portal model).

**2026-10-25 round (e), the gate wall and the mountain (branch mapedit/77-gate-wall).** The user, at 14967 Under a Grey
Stone Cliff, in the main build, verbatim: "Mapedit 77. What has to happen: rooms 14968, 14963 need to move west and become
the actual wall the moria gate is drawn on. it may be our rock wall, would be great. the rest of the space east must become
the higher mountain the moria is hidden in. What is this 'tower' in 14741 btw? It must be the exit down?"

Before (top-down): the Doors picture on a small pale box standing on the strip by the lake (InlayDoor's slab, 9 x 8.5 x 3,
its top lit cream), a rolling grey slope east of it, 14968/14963 two cells further east at (365,-159)/(365,-160), and a
dark tower standing in the lake at 14741.

Per cell (MMapper cells, north y+1), checked against the user's lines:

| cell | before | after | the user's words |
|---|---|---|---|
| (363,-159) | empty land of the slope east of the strip | 14968 The Top of Moria Walls (moved from (365,-159)), straight east of 14966; its west side the cliff | "rooms 14968, 14963 need to move west and become the actual wall" |
| (363,-160) | the Moria portal's cell (look none since c), the free-standing inlay slab against it | 14963 The Top of Moria Walls (moved from (365,-160)), straight east of 14967; the Doors' inlay on its face toward 14967 | "...the actual wall the moria gate is drawn on" |
| 14966 east, 14967 east | 14967 east rock + inlay; 14966 east by the rules | both rock (hand); HS.39 set_in east by 18: a hand cliff, the shelf at least 18 over the strip | "it may be our rock wall, would be great" |
| (364..366,-161..-157), no room | the bake's rolling slope | LH.2 summit at (365,-159.5), 110 (about 25 over the shelf), radius 3, steepest west (1.6) behind the shelf; room cells keep their floors | "the rest of the space east must become the higher mountain the moria is hidden in" |
| (365,-159), (365,-160) | 14968, 14963 | empty, part of LH.2's mountain | "the rest of the space east" |
| 14741 (361,-160) | a "tower": the underwater instance's shaft rim at the water's face on a 9-unit foot of rock to the bed | nothing of the instance at the surface; the room's own mouth on the bed, now dark, and the down marker | "What is this 'tower' in 14741 btw? It must be the exit down?" |
| 14969 (362,-157), 14738 (361,-161), the Goats Trail, the Rimy Cave climb | as the 2026-10-24 pack put them | unchanged (no collision) | not named; kept |

What the tower was: yes, the exit down. 14741's down is the main way into space:underwater-in-the-festering-lake; a space
entered by a way down is drawn as the head of its stairwell, here a shaft's rim (PortalIcon.build_shaft_rim()), at the room's
floor, which in a water room is the water's face (61.75); ModelFooting then seated it on a foot of rock down to the lake bed
(about 54), Portal_shaft/Foot 8.8 tall: a tower in the lake. The rule now (MapLayout.water_down()): a way down out of
WATER, RAPIDS or UNDERWATER into a space stands no model; the room's own way down is its mouth on the bed (GroundWayBuilder.mouth()),
dark there too (MapRoomView), and the down marker. The same holds for the other lake downs (14742, 14743, 14973).

Code: MapLayout.water_down() (+ tests/local_spaces_synthetic_smoke.gd check_water_down(); local_spaces_smoke's
stairwell check skips a water anchor); MapRoomView's mouth dark out of water; MapWindow.update_owners(): a side with an inlaid
door is shown from its own room (14963 across with the lower id had hidden the Doors' face); InlayDoor's stone the land
rock's grey (0.5, 0.5, 0.51), not the warm pale grey read as cream.

Walkable steps: 14969 (362,-157) south to 14968 (363,-159) was a 5-cell jump, now 3 (one east, two south) over the shelf;
14963 (363,-160) south (CLIMB) to 14738 (361,-161) was 5, now 3, two west one south, the pathway up the narrowing shelf "a
trail leading up to the southwest". Neither is one step: 14969 keeps its way west to 14970 (one step) and the trail its
place, as the user did not name them. HS.39's 18 keeps 14963 (at least 82.7) under 14738 (about 85), up its climb as its
words say.

Not done here: the land. The rock wall and the mountain are bake inputs (HS.39, LH.2); the captures of this round show the
rooms moved on the old land (the slab still free-standing on the strip, the shelf's rooms on the old slope). Needs a found
refresh (space:moria's footprint (363,-160) is now 14963's cell; no clash today, look none) and a release bake, then a look
from 14967 east: the slab should stand in the cliff face; if the cliff stands back more than the slab's 3 deep, deepen it.
Captures: storage/tmp/mapedit-77/before/, after/ (gate-eyes, gate-above, gate-oblique, lake-14741).
Undo: drop the 14968, 14963, 14966 lines of tools/place_by_hand/mapedit77_festering_lake.json (and their layout_hand.json
entries), HS.39, LH.2; the code rules stand on their own.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already held: (a), (b), (c), (d) west part and round (e) are in the layer (spec mapedit77_festering_lake.json, no drift), HS.39 and LH.2 in the hand layers; the sign is the inlay door (code of 2026-10-24). No new user words since 2026-10-25. The old Found line no longer names a SHA (task_index check). Left: the look after a release bake (the rock wall and the mountain are bake inputs). Undo: as the rounds above. Visual acceptance: pending.
