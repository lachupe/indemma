---
id: "MAPEDIT.63"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.63"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.63 — Spidery Grove 106290 and its chunk fit their exits; the Eerie Forest ridge (109014, 106065) a storey up

## Request

The user, 2026-10-18, verbatim:
1. "mapedit request 106290 is just shifted to the side, but it feels like this should just fit fine to the exits. There is a chunk of
   6-7 rooms and 3 exits which seems to fit into the place given to it. If now, i bet one or two squeezed room or small instance for the
   indoor rooms would fix the issue"
2. "Oh, it seems the problem is this room 106065 which is actually a storey up from the rooms below. There is even an exit up"
3. "The room south of it may bbe again lowered"

Rooms / stable keys (MMapper cells, adra.xml; all storey 0 as MMapper draws them, the layout keeps those cells today):
| room | name | terrain | MMapper | exits |
| 106290 | Spidery Grove | FOREST | (522,-71) | north 106280 (521,-76), south 109056 |
| 109056 | A Tunnel under the Forest | TUNNEL | (522,-72) | north 106290, south 108901 |
| 108901 | Ravaged Mirkwood | FOREST | (522,-73) | north 109056, south 106433 |
| 106433 | Dreary Forest | FOREST | (522,-74) | north 108901, east 106432, west 108895 |
| 106432 | Dreary Forest | FOREST | (523,-74) | west 106433, south 106431 (521,-81) |
| 108895 | A Tunnel under the Forest | TUNNEL | (521,-74) | east 106433, west 106628 |
| 106628 | A Ravaged Forest | FOREST | (520,-74) | east 108895, north 108907 (518,-79) |
| 108907 | A Ravaged Forest | FOREST | (518,-79) | south 106628, up 109014, west 112465 |
| 109014 | Eerie Forest | FOREST | (519,-79) | down 108907, east 109015, south 106065 |
| 109015 | A Ridge above the Road | FOREST | (520,-79) | north 105938 (Old Forest Road, 520,-78), west 109014 |
| 106065 | Eerie Forest | FOREST | (519,-80) | north 109014, south 106063 |
| 106063 | Murky Forest | FOREST | (519,-81) | north 106065, south 106062, east 106064 |

The chunk (106290, 109056, 108901, 106433, 106432, 108895, 106628) is drawn at y -71..-74, north of the rows it joins: its three
exits out are 106290 north -> 106280 (five cells south of it), 106432 south -> 106431 (seven south), 106628 north -> 108907 (five south),
so every one runs backwards over the land. MMapper put the Eerie Forest ridge (109014, 106065; 109015 "A Ridge above the Road":
"The forest rises into a ridge, overlooking the surrounding area. An old forest trail lies far below, to the north") on storey 0 in the
cells the chunk's exits point into; 108907's way UP to 109014 says the ridge is a storey over the forest round it.
Expected result: 109014 and 106065 (and 109015, the ridge above the road, to confirm by its words) a storey up over the ground rooms
there (the ridge), so their storey-0 cells are free; 106063 Murky Forest stays/returns at the ground ("may be again lowered"); the chunk
moved south into the free place so 106280 -> 106290 south, 106628 -> 108907 north and 106432 -> 106431 south meet as compass neighbours
(the two tunnels 109056 and 108895 may be squeezed or a small instance, as the user offers, if the place is short). Check every compass
way of the chunk and of 106280, 108907, 106431 meets after the move; no other room moves.

Small compatible requests share one batch owner/worktree and validation report; follow the batch workflow in `docs/agent-workflow.md`.


### Item 2 (same batch), 2026-10-18

The user, verbatim: "106126 should be a small squeezed in instance".
106126 Decomposed Cottage within Dense Vegetation (FOREST, MMapper (526,-86); "Two and a half walls and a narrow, unoccupied floor space
between the invading bushes, vines and a massive, fallen tree trunk is all that is left of this cottage"), exits [north] door -> 106127
Mirkwood Forest (527,-83) and [east] door -> 106094 Deep in the Mirkwood Tangle (528,-83): both three cells away, and 106127 and 106094 are
side by side, so no cell is south of the one and west of the other. Expected result: 106126 a small instance of its own (a hand space,
display portal: a ruined cottage's mouth/door model) squeezed in where both its doors can meet: entered from 106127 by its south side
(106127's south exit is 106126) and from 106094 by its west side (106094's west exit is 106126), e.g. a small footprint at the shared corner
of the two cells; its old cell (526,-86) freed. Both doors drawn as doors.
The user, then: "Needs some forest-instance type of entrance": the entrance is a forest one, not a house's door model: a gap in a
thicket or under a fallen trunk with a glimpse of the ruined walls behind (a new portal icon kind for a place inside the woods, e.g.
"thicket"), on both sides it is entered from.


### Item 3 (same batch), 2026-10-18

The user, verbatim: "110086 and 110087 should be an instance, though if possible turned a bit to the west, while the exit leads to 107960,
as oneway".
Rooms (both world rooms today, no space): 110086 Avenue of Black, Wild Willows (FOREST, MMapper (539,-87)), [north] door -> 105962 Old
Forest Road (BRUSH, (540,-82); its south exit is the [door] to 110086), south -> 110087; 110087 Avenue of Black, Wild Willows (FOREST,
(539,-88)), north -> 110086, south -> 107960 Murky Part of Mirkwood (FOREST, (539,-83); no exit back: a one-way out). Words: "a surprisingly
straight and clear passageway that cuts through the wilderness in north-south direction ... dense shrubs of black willow"; "a twisting and
narrow pathway ... an exceptionally dense and bushy cluster of black willow trees".
Expected result: one hand space, display portal, holding 110086 and 110087, entered from 105962 by its south side (the door, a forest
entrance as item 2's: an opening in the black willows); the instance laid out turned a little to the west (its avenue running from the
door south-west rather than straight south), as the user asks "if possible"; 110087's south exit leaves the instance into 107960 as a
one-way (drawn as a one-way exit from the instance's south end: the figure comes out in 107960; 107960 shows no way back); their old cells
(539,-87), (539,-88) freed.


### Item 4 (same batch), 2026-10-18

The user, verbatim: "108657 should be south of 107274 and this whole zone can properly fit into its place".
MMapper (z 0; north is +y): 107274 A Decaying Fir Tree (571,-76), south -> 108657, east 107273, west 107275. The zone behind it is four rooms,
joined to the rest only by 108657's north: 108657 An Old Overgrown Path (572,-74; north 107274, south 111069, west 108658), 108658 Amidst
Twisted Trees (571,-74; east 108657), 111069 Narrow Tunnel (TUNNEL, 572,-75; north 108657, west 111070), 111070 Rocky Tunnel (TUNNEL,
571,-75; east 111069). MMapper draws the block NORTH of 107274 (rows -74/-75), so the way south runs backwards.
Cells south of 107274: (571,-77) free, (570,-77) free, (572,-77) 107272 Dark Dense Forest; row -78: 107262, 107270, 107269 taken.
Expected result: 108657 directly south of 107274 at (571,-77), 108658 west of it at (570,-77); the two tunnels (TUNNEL) under it - a storey
down under 108657/108658 if their words allow (a tunnel from a forest path), else squeezed halves - so 108657's south and 111069/111070's
way meet; the old cells (571..572,-74..-75) freed. Check: 107274 south meets 108657; nothing else moves (107272, row -78 stay).


### Item 5 (same batch), 2026-10-18

The user, verbatim: "108137 should be instance, then 107348 and its followup rooms may be placed where they fit on the map, just following
the exits".
Today (found.json): 108137 Dark, Narrow Tunnel (TUNNEL, MMapper (567,-74)) is in cave:mume:8039398 (rule cave, display MINIATURE, anchor
108136 Enclosure of Black Trees (567,-75), entered by 108136's north), with 109267 A Webbed Spider Lair (CAVERN), 109268, 109269; footprint
(567..568,-74..-73). 107348 Deep in a Thicket and its rooms are in enclosed:mume:4244461 (rule enclosed, display PORTAL, anchor 107347,
entered by 107347's east [door] and by 108136's west [door] to 107351): 107348, 107349 Woven Lair between the Trees (down [door] 111042),
107350 A Webbed Hole (down 107351), 107351, 111042 Rough, Earthy Tunnel, 111043 Winding Earthy Tunnel; footprint (564..565,-76).
Expected result: (a) cave:mume:8039398 a hand entry display "portal" (an instance: the spider lair 108137/109267-109269, entered from
108136's north side, a forest entrance as items 2-3: a web-hung opening between the trunks); (b) enclosed:mume:4244461 a hand entry
display "group"/world (no instance): 107348-107351 laid on the map in the cells their exits give - 107348 east of 107347 [door], 107349
east of 107348, 107350 east of 107349, 107351 a storey under 107350 (its down) and west of 108136 (108136's west [door]); 111042 a storey
under 107349 (its down [door]), 111043 north of 111042 - in free cells or squeezed, each compass way meeting its room. Check the doors
and the ups/downs; no other room moves.


### Item 6 (same batch), 2026-10-18

The user, verbatim: "This room 111044 may go one storey below and then 108128 and 107344 may seemlessly connect above it. other option
111044 may be an instance and squeeze in the room 1s".
111044 Secluded Animal Trail (FOREST, MMapper (565,-77); "Thick brambles and fallen trees have closed off this secluded area from the
surrounding forest"), exits [south] door -> 107256 Deserted Orc Camp (565,-78; its north is the door to 111044), down -> 111043 Winding
Earthy Tunnel (564,-74; item 5's tunnel; one-way: 111043 has no up). It stands in the cell between 108128 Among the Twisted Trees
(564,-77) and 107344 A Humid Forest (566,-77), whose exits join them east-west (108128 east -> 107344, 107344 west -> 108128) across it.
Expected result, the user's first option: 111044 a storey under (565,-77) (a sunken hollow under the brambles), its door south to 107256
kept (107256's north door leads down into it), its down to 111043 (item 5's tunnel, a storey further down or beside it as item 5 lays it);
108128 and 107344 meeting over it as compass neighbours (both widened into the cell's halves, or one shifted, so their shared side is one
side). The second option, if the first doesn't fit: 111044 a small instance (portal) squeezed into the rooms there, entered by 107256's
north door. Do the first unless the layout shows it cannot work; say which in the report.


### Item 7 (same batch), 2026-10-18

The user, verbatim: "107265 must be an instance 1n and free space for 107315 connecting to normal placed 107316".
107265 The Cave-like Bower (FOREST, MMapper (570,-81,z0); "looks amazingly like a cave, a strange cave where the surfaces are of living wood,
not stone"), one exit: north [door] -> 107260 Deep Forest Prominence (570,-80; its south [door] to 107265). 107315 Dead Forest along the Road
(569,-81,z1; north -> 107259, east -> 107316) and 107316 Sinister Forest (570,-81,z1; west -> 107315, east -> 107314) are on MMapper's z1.
Expected result: 107265 a hand space of its own, display portal (an instance; a forest entrance as items 2-3: a dark bower of living wood
between the trees), entered from 107260 by its south door; its cell freed; 107315 placed in the free space so it meets 107316 (placed
normally, as the layout has it now) by its east and 107259 by its north - check where the layout puts 107259 and 107316 today and give
107315 the cell between them. Besides 106715 below, no other room moves.
The user, then, verbatim: "Also to the previous point 106715 must be squeezed into 107235 instead". 106715 Foggy Tree Line (FOREST,
(569,-81,z0); south -> 106230, west -> 107235) stands in the cell 107315 needs; 107235 Misty Woodland (568,-81; east -> 106715, west [door]
-> 107236). So: 107235 the west half and 106715 the east half of (568,-81) (their shared side kept, 107235's west door and 106715's south
to 106230 still meeting), and (569,-81) free for 107315.


### Item 8 (same batch), 2026-10-18

The user, verbatim: "106254 mmust be above it's parent room. 106275 instance or storey under its parent room 106266".
(a) 106254 A Spider's Lair (FOREST, MMapper (572,-86,z0); "The upper part of the tree ... This tree-top hideout"), only exit down [climb]
-> 106251 Corner of Mirkwood (572,-85; up [climb] -> 106254). MMapper puts the tree top in the next cell south at the ground. Expected: 106254
a storey over 106251 in 106251's cell (the tree's crown), its cell (572,-86) freed; the climb a way up the trunk (the E9 rule: a room reached
only by up whose words put it up a tree stands over its base).
(b) 106275 Inside a Tree (TUNNEL, (570,-86,z0); "a wide open space inside this dead, fallen tree ... To the east the trunk ends at a network of
tangled roots"), exits east [door] -> 106267 In Front of Giant Roots, west -> 106274 The Twisted Forest Floor, up [door] -> 106266 On a Giant,
Fallen Trunk (570,-85; down [door] -> 106275). Expected: 106275 a storey under 106266 in its cell (inside the trunk under the trunk's top),
or, if its east and west neighbours cannot meet it there, a small instance entered from 106266 by its down door (the user's two options; the
storey first). 106267's west and 106274's east must still lead into it.
(c) The user, verbatim: "107233 must be storey up the parent room". 107233 On the Dark Branches (FOREST, (564,-86,z0); "Up here in towards
the top edge of the canopy ... Three large branches come together here, forming a natural platform"), only exit down [door] -> 107230 Deep in
the Forest (564,-85; up [door] -> 107233). Expected: 107233 a storey over 107230 in its cell (the canopy platform), its cell (564,-86) freed;
the way a climb up the trunk with its door. Same rule as (a) and E9.


### Item 9 (same batch), 2026-10-18

The user, verbatim: "116267 and its 2 x 4 zone fits well into the map, no need to shift it away".
Today (found.json): enclosed:mume:9670635 (rule enclosed, display PORTAL: an instance, footprint (574..575,-85..-84), anchor 111280 by its
east [door] to 116267), 10 rooms: 116267 Deep in the Forest of Mirkwood (574,-85; west [door] 111280, north 111348, east 111282), 111348
(574,-84), 111349 Dense Forest (575,-84), 111282 Sticky Path in the Forest (575,-85), 111350/111351/111352 Forest of Cobwebs (576,-85),
(577,-85), (576,-84), 111355 Gruesome Spider Lair (577,-84), and under 111350/111351 by their downs: 111353 Spider Hatchery (CAVERN) and
111354 Gruesome Feeding Cave (MMapper draws them at (576,-86) and (577,-86), z0).
Expected result: no instance; the zone in the world at its MMapper cells (x 574-577, rows -85 and -84: the 2 x 4 the user names), 116267
meeting 111280 by its west door; 111353 and 111354 a storey under 111350 and 111351 (their ups), unless their cells at row -86 are free
and the words put them beside (the Hatchery is a CAVERN: under). A hand entry turning the space to display "group" (as MAPEDIT.62 did for
Southern Mirkwood), with the user's words. Check its ways meet and nothing else moves.


### Item 10 (same batch), 2026-10-18

The user, verbatim: "112029 instance". 112029 Hidden Stream (CAVERN, MMapper (582,-74,z-1); "This narrow tunnel runs a few feet beneath the
forest floor of Mirkwood ... A small stream of black water crosses the tunnel"), a world room today (no space), exits [east] door -> 111327
Menacing Forest and [west] door -> 111639 Rotting Trees (both lead back into it). Expected: a hand space of its own, display portal (an
instance), entered from both 111327 (by its west door) and 111639 (by its east door): a hidden tunnel mouth in the forest floor at each
(a forest/root entrance as items 2-3); its cell freed.

## Edit and acceptance

Batch / shared handoff: next map-edit batch (with the bake round after trails7)
Edit / owned layer entries: data/overlays/spaces.json hand positions/storeys (tools/place_by_hand.py), undo in its journal
Dependencies / unresolved choices: none; the exact cells are the worker's, by the table above

## Result and handoff

Batch: mapedit8 (worker for the coordinator), branch height/mapedit8, worktree .claude/worktrees/mapedit8; with MAPEDIT.64 and the
leftovers (25, 38, 46/59, 55, 60).
Edit / owned layer entries: tools/place_by_hand/mapedit63_mirkwood.json applied to data/overlays/spaces.json (14 spaces, 29 rooms' lines,
every evidence tagged "(tools/place_by_hand.py, mapedit63-mirkwood)"); data/overlays/heights_hand.json HS.25-HS.27 (the ridge's
storeys, reason (c)); the tree-top rule in code (RoomPositions.place_treetops()); the forest portal kind "thicket" (PortalIcon,
LayoutPlacement.forest_entrance()).
Undo: delete the spec's spaces and rooms from spaces.json (every line whose evidence ends with the tag; `place_by_hand.py apply` of an
empty spec of the same name), drop HS.25-27, `git revert` the rule commits.

Per item (cells are MMapper x, y; storey; north is +y):
- 1 done: the ridge 109014, 106065, 109015 a storey up (109015 by its words: "The forest rises into a ridge ... trail far below");
  the chunk moved into the freed cells in its own shape: 106290 (521,-77) south of 106280, 108901 (520,-79), 106433 (520,-80),
  106432 (521,-80) north of 106431, 108895 (519,-80), 106628 (518,-80) south of 108907; the tunnel 109056 a small instance (the user's
  offer) between 106290 and 108901, under the Old Forest Road; the deathtrap 112511 (never drawn) a storey over 111059, its climb.
  106063 stays at the ground. Ways between storeys on purpose: 106063 north / 106065 south, 109015 north / 105938.
- 2 done: 106126 an instance entered from 106127 (south) and 106094 (west, an entrance), forest entrance.
- 3 done: 110086+110087 an instance from 105962's south, 110087 half a cell west in its own frame (turned a bit west); out one-way
  into 107960.
- 4 done: 108657 (571,-77) south of 107274, 108658 (570,-77), both inside enclosed:mume:16527257's frame; the tunnels 111069/111070
  a storey under them (taken into that place, the rule's miniature cave:mume:11351350 rejected): 108657 south is a way down.
- 5 done: (a) cave:mume:8039398 a portal (web-hung forest entrance); (b) enclosed:mume:4244461 and its nested cave:mume:1717477
  rejected: 107348 (564,-76), 107349 (565,-76), 107350 (566,-76), 107351 a storey under 107350 reaching under the cell west of
  108136 (1x2), 111042 under 107349, 111043 south of 111042 (the exits say south; the request's "north" was the other way round).
  108136 west door into 107351 crosses a storey (one arrow).
- 6 done, the second option: 111044 an instance from 107256's north door; 108128 and 107344 widened to 1.5 cells to meet over its
  freed cell. The first option (a storey under) would leave 111044's south door to 107256 between storeys and take the cell under
  it that item 5's 111043 needs.
- 7 done: 107265 an instance from 107260's south door (a small footprint inside 107260); 106715 the east half and 107235 the west half
  of (568,-81); 107315 the whole of (569,-81), 107316 the whole of its own cell (570,-81) (hand sizes; the bake's old halves in
  heights.json `squeezed` go with the rebake).
- 8 done: (a) 106254 and (c) 107233 a storey over their bases by the tree-top rule (no hand line); (b) 106275 an instance entered from
  106266 by its down door, with 106267 (west) and 106274 (east) as entrances (a storey under 106266 would leave both between storeys).
- 9 done: enclosed:mume:9670635 rejected, its 8 rooms in the world at their MMapper cells; 111353/111354 (cave:mume:36809 rejected)
  a storey under 111350/111351.
- 10 done: 112029 an instance from 111327 (west door) and 111639 (east door, an entrance), forest roots entrance.

Arrow census (tools/arrow_census.gd, shipped layers): 331 -> 315 map-wide; among the batch's rooms 24 -> 8 (left: 106063/106065,
109015/105938 between storeys as asked; 107315/107316 until the rebake drops the old squeeze; 107351/108136 the door down).

Item 1
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 106290 | Spidery Grove | (522,-71) st0 | (521,-77) st0 | world | north 106280 meets; south 109056 meets (door into/out of the instance) |
| 109056 | A Tunnel under the Forest | (522,-72) st0 | (522,-72) st0 | forest:hand:tunnel-under-the-forest | north 106290 meets (door into/out of the instance); south 108901 meets (door into/out of the instance) |
| 108901 | Ravaged Mirkwood | (522,-73) st0 | (520,-79) st0 | world | north 109056 meets (door into/out of the instance); south 106433 meets |
| 106433 | Dreary Forest | (522,-74) st0 | (520,-80) st0 | world | north 108901 meets; east 106432 meets; west 108895 meets |
| 106432 | Dreary Forest | (523,-74) st0 | (521,-80) st0 | world | south 106431 meets; west 106433 meets |
| 108895 | A Tunnel under the Forest | (521,-74) st0 | (519,-80) st0 | world | east 106433 meets; west 106628 meets |
| 106628 | A Ravaged Forest | (520,-74) st0 | (518,-80) st0 | world | north 108907 meets; east 108895 meets |
| 108907 | A Ravaged Forest | (518,-79) st0 | (518,-79) st0 | world | south 106628 meets; west 112465 meets; up 109014 meets |
| 109014 | Eerie Forest | (519,-79) st0 | (519,-79) st1 | world | east 109015 meets; south 106065 meets; down 108907 meets |
| 109015 | A Ridge above the Road | (520,-79) st0 | (520,-79) st1 | world | north 105938 doesn't meet; west 109014 meets |
| 106065 | Eerie Forest | (519,-80) st0 | (519,-80) st1 | world | north 109014 meets; south 106063 doesn't meet |
| 106063 | Murky Forest | (519,-81) st0 | (519,-81) st0 | world | north 106065 doesn't meet; east 106064 meets; south 106062 meets |
| 106280 | A Shaded Forest | (521,-76) st0 | (521,-76) st0 | world | east 106293 meets; south 106290 meets; west 106279 meets |
| 106431 | Mirkwood Forest | (521,-81) st0 | (521,-81) st0 | world | north 106432 meets; east 106434 meets; south 106717 meets; west 106064 meets |

Item 2
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 106126 | Decomposed Cottage within  | (526,-86) st0 | (526,-86) st0 | forest:hand:decomposed-cottage | north 106127 meets (door into/out of the instance); east 106094 meets (door into/out of the instance) |
| 106127 | Mirkwood Forest | (527,-83) st0 | (527,-83) st0 | world | north 106128 meets; south 106126 meets (door into/out of the instance) |
| 106094 | Deep in the Mirkwood Tangl | (528,-83) st0 | (528,-83) st0 | world | north 106095 meets; south 106090 meets; west 106126 meets (door into/out of the instance) |

Item 3
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 110086 | Avenue of Black, Wild Will | (539,-87) st0 | (539,-87) st0 | forest:hand:avenue-of-black-willows | north 105962 meets (door into/out of the instance); south 110087 meets |
| 110087 | Avenue of Black, Wild Will | (539,-88) st0 | (538.5,-88) st0 | forest:hand:avenue-of-black-willows | north 110086 meets; south 107960 meets (door into/out of the instance) |
| 105962 | Old Forest Road | (540,-82) st0 | (540,-82) st0 | world | north 107995 meets (door into/out of the instance); east 105963 meets; south 110086 meets (door into/out of the instance); west 105961 meets |
| 107960 | Murky Part of Mirkwood | (539,-83) st0 | (539,-83) st0 | world | east 106020 meets; south 106008 meets; west 107961 meets |

Item 4
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 107274 | A Decaying Fir Tree | (571,-76) st0 | (571,-76) st0 | enclosed:mume:16527257 | east 107273 meets; south 108657 meets; west 107275 meets |
| 108657 | An Old Overgrown Path | (572,-74) st0 | (571,-77) st0 | enclosed:mume:16527257 | north 107274 meets; south 111069 inside; west 108658 meets |
| 108658 | Amidst Twisted Trees | (571,-74) st0 | (570,-77) st0 | enclosed:mume:16527257 | east 108657 meets |
| 111069 | Narrow Tunnel | (573,-75) st0 | (571,-77) st-1 | enclosed:mume:16527257 | north 108657 inside; west 111070 meets |
| 111070 | Rocky Tunnel | (572,-75) st0 | (570,-77) st-1 | enclosed:mume:16527257 | east 111069 meets |

Item 5
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 108136 | Enclosure of Black Trees | (567,-75) st0 | (567,-75) st0 | world | north 108137 meets (door into/out of the instance); south 107338 meets (way); west 107351 doesn't meet |
| 108137 | Dark, Narrow Tunnel | (568,-74) st0 | (567,-74) st0 | cave:mume:8039398 | north 109267 meets; south 108136 meets (door into/out of the instance) |
| 109267 | A Webbed Spider Lair | (568,-73) st0 | (567,-73) st0 | cave:mume:8039398 | south 108137 meets; west 109268 meets |
| 109268 | A Horrifying Chamber | (567,-73) st0 | (566,-73) st0 | cave:mume:8039398 | east 109267 meets; south 109269 meets |
| 109269 | Chamber Covered by Spider  | (567,-74) st0 | (566,-74) st0 | cave:mume:8039398 | north 109268 meets |
| 107347 | Dense, Black Forest | (563,-76) st0 | (563,-76) st0 | world | east 107348 meets; south 107346 meets; west 107525 meets |
| 107348 | Deep in a Thicket | (564,-76) st0 | (564,-76) st0 | world | east 107349 meets; west 107347 meets |
| 107349 | Woven Lair between the Tre | (565,-76) st0 | (565,-76) st0 | world | east 107350 meets; west 107348 meets; down 111042 meets |
| 107350 | A Webbed Hole | (566,-76) st0 | (566,-76) st0 | world | west 107349 meets; down 107351 meets |
| 107351 | Giant, Webbed Cavern | (566,-76) st-1 | (566,-75.5) st-1 1x2 | world | east 108136 doesn't meet; up 107350 meets |
| 111042 | Rough, Earthy Tunnel | (564,-73) st0 | (565,-76) st-1 | world | south 111043 meets; up 107349 meets |
| 111043 | Winding Earthy Tunnel | (564,-74) st0 | (565,-77) st-1 | world | north 111042 meets |

Item 6
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 111044 | Secluded Animal Trail | (565,-77) st0 | (565,-77) st0 | forest:hand:secluded-animal-trail | south 107256 meets (door into/out of the instance); down 111043 meets (door into/out of the instance) |
| 107256 | Deserted Orc Camp | (565,-78) st0 | (565,-78) st0 | world | north 111044 meets (door into/out of the instance); east 107255 meets |
| 108128 | Among the Twisted Trees | (564,-77) st0 | (564.25,-77) st0 1.5x1 | world | east 107344 meets; south 108129 meets; west 107346 meets |
| 107344 | A Humid Forest | (566,-77) st0 | (565.75,-77) st0 1.5x1 | world | east 107338 meets; west 108128 meets |

Item 7
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 107265 | The Cave-like Bower | (570,-80.75) st0 1x0.5 | (570,-81) st0 | forest:hand:cave-like-bower | north 107260 meets (door into/out of the instance) |
| 107260 | Deep Forest Prominence | (570,-80) st0 | (570,-80) st0 | world | north 107261 meets; east 107266 meets; south 107265 meets (door into/out of the instance); west 107259 meets |
| 107315 | Dead Forest along the Road | (569,-80.75) st0 1x0.5 | (569,-80.75) st0 1x0.5 | world | north 107259 meets; east 107316 doesn't meet |
| 107316 | Sinister Forest | (570,-81.25) st0 1x0.5 | (570,-81.25) st0 1x0.5 | world | east 107314 meets; west 107315 doesn't meet |
| 107259 | Withering Forest | (569,-80) st0 | (569,-80) st0 | world | north 107257 meets; east 107260 meets; south 107315 meets |
| 106715 | Foggy Tree Line | (569,-81.25) st0 1x0.5 | (568.25,-81) st0 0.5x1 | world | south 106230 meets; west 107235 meets |
| 107235 | Misty Woodland | (568,-81) st0 | (567.75,-81) st0 0.5x1 | world | east 106715 meets; west 107236 meets |
| 106230 | Narrow Forest Road | (568,-82) st0 | (568,-82) st0 | world | north 106715 meets; east 106233 meets; west 106227 meets |

Item 8
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 106254 | A Spider's Lair | (572,-86) st0 | (572,-85) st1 | world | down 106251 meets |
| 106251 | Corner of Mirkwood | (572,-85) st0 | (572,-85) st0 | world | north 106248 meets; east 111280 meets; west 106267 meets; up 106254 meets |
| 106275 | Inside a Tree | (570,-86) st0 | (570,-86) st0 | forest:hand:inside-a-tree | east 106267 meets (door into/out of the instance); west 106274 meets (door into/out of the instance); up 106266 meets (door into/out of the instance) |
| 106266 | On a Giant, Fallen Trunk | (570,-85) st0 | (570,-85) st0 | world | north 106265 meets; west 106268 meets; down 106275 meets (door into/out of the instance) |
| 106267 | In Front of Giant Roots | (571,-85) st0 | (571,-85) st0 | world | north 106264 meets; east 106251 meets; west 106275 meets (door into/out of the instance) |
| 106274 | The Twisted Forest Floor | (569,-86) st0 | (569,-86) st0 | world | east 106275 meets (door into/out of the instance); west 106269 meets (way) |
| 107233 | On the Dark Branches | (564,-86) st0 | (564,-85) st1 | world | down 107230 meets |
| 107230 | Deep in the Forest | (564,-85) st0 | (564,-85) st0 | world | north 107228 meets; east 107231 meets; west 107229 meets; up 107233 meets |

Item 9
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 116267 | Deep in the Forest of Mirk | (574,-85) st0 | (574,-85) st0 | world | north 111348 meets; east 111282 meets; west 111280 meets |
| 111348 | Deep in the Forest of Mirk | (574,-84) st0 | (574,-84) st0 | world | east 111349 meets; south 116267 meets |
| 111349 | Dense Forest | (575,-84) st0 | (575,-84) st0 | world | west 111348 meets |
| 111282 | Sticky Path in the Forest | (575,-85) st0 | (575,-85) st0 | world | east 111350 meets; west 116267 meets |
| 111350 | Forest of Cobwebs | (576,-85) st0 | (576,-85) st0 | world | north 111352 meets; east 111351 meets; west 111282 meets; down 111353 meets |
| 111351 | Forest of Cobwebs | (577,-85) st0 | (577,-85) st0 | world | north 111355 meets; west 111350 meets; down 111354 meets |
| 111352 | Forest of Cobwebs | (576,-84) st0 | (576,-84) st0 | world | south 111350 meets |
| 111355 | Gruesome Spider Lair | (577,-84) st0 | (577,-84) st0 | world | south 111351 meets |
| 111353 | Spider Hatchery | (576,-86) st0 | (576,-85) st-1 | world | east 111354 meets; up 111350 meets |
| 111354 | Gruesome Feeding Cave | (577,-86) st0 | (577,-85) st-1 | world | west 111353 meets; up 111351 meets |
| 111280 | Whispering Mirkwood | (573,-85) st0 | (573,-85) st0 | world | north 111283 meets; east 116267 meets; west 106251 meets |

Item 10
| room | name | before | after | frame/space after | exits after |
|---|---|---|---|---|---|
| 112029 | Hidden Stream | (582,-73.75) st0 1x0.5 | (582,-74) st-1 | forest:hand:hidden-stream | east 111327 meets (door into/out of the instance); west 111639 meets (door into/out of the instance) |
| 111327 | Menacing Forest | (581,-78) st0 | (581,-78) st0 | world | east 111326 meets; west 112029 meets (door into/out of the instance) |
| 111639 | Rotting Trees | (579,-78) st0 | (579,-78) st0 | world | east 112029 meets (door into/out of the instance); west 111629 meets |

Focused checks: architecture, found_fresh, local_spaces, legend_home, forest_portal, room_card smokes ok; entrances_smoke only the old Moria float; height_invariants_smoke differs from its golden (not accepted; see the batch report).
Found refresh: done by mapedit8 (story off), the release bake 718711e9f (grid sha256 19955e71cf3c...), found header fresh after it.
Visual acceptance: not inspected.
Status then: needs-verification (the user's look).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
