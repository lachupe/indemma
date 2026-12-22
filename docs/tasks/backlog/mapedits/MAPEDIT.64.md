---
id: "MAPEDIT.64"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.64"
owner: "unassigned"
closed: "2026-11-02"
---

# MAPEDIT.64 — Place reading: the Windswept Hills (107788), its ravine and caverns, laid out by their words into the forest south

## Request

The user, 2026-10-18, verbatim: "mapedit request - we need place reading of 107788 and its rooms. this subarea starts at 107778, 107805,
107493, 106369. It seems rather complicated, many storey, with vivid and exact descriptions, which room is located where. It needs reading
and attempt to lay it out correctly, as descriptions suggest. Goal - integrate it into the main landmass of the forest south".

The subarea (MMapper cells, all z 0 as MMapper draws them; ways up/down make it several storeys), north of Mirkwood's row y -78..-79:
- the hills: 107779 Steep Hillside (543,-69), 107780 Stony Hills, 107781/107782 Forested Hills, 107783 Mirkwood Forest, 107785 Cocoons Hanging
  in the Dark (548,-69), 107788 Windswept Hills (545,-70; down 107790), 107787, 107784/107786 Deep in Mirkwood Forest (548,-70; south 106369);
- the ravine: 107790 Top of a Narrow Ravine (544,-71; up 107788), 107789 On a Flat Shelf of Rock (545,-71; down 107803), 107791 In a Narrow
  Ravine, 107792/107793 At the Bottom of a Ravine (543,-72/-73), 107795 In a Narrow Ravine, 107804 Bottom of a Crevice (543,-75; up 107805);
- the caverns: 107794/107797 Beneath an Overhang, 107796 Cavern Juncture, 107798 In a Dank Tunnel, 107799 A Crude Armoury, 107800 End of a
  Dark Tunnel, 107801 A Large Grotto, 107802 In a Natural Cavern, 107803 On a Wide Ledge (546,-72; down 107708 On an Expanse of Black Moss,
  545,-78), 108616 Hidden Gate (542,-73; west to the Underground Ravine 108615 and the goblin tunnels 108613-108617);
- 107494 (north of 107493) and whatever else the reading finds of the place.
Entrances from the forest south (the user's): 107778 Rocky Hills (542,-77; north 107779, down 107753), 107805 Crevice in the Hills (543,-78;
down 107804, south 106358), 107493 Rocky Hills (544,-78; north 107494, down 106358), 106369 North of a Rocky Outcropping (547,-78; north
107786). Today MMapper draws the subarea as a block standing north of the forest, its rows at y -69..-75 joined to the forest's row -78 by
ways that run several cells (107786 -> 106369 eight south, 107803 down -> 107708, 107804 up -> 107805).

Expected result: one place reading (tools/place_reading.py, archive: tasks/place-readings/DESIGN.md (git tag docs-archive-2026-10-21): one reader reads ALL the rooms of the place)
of these rooms and their words, then the layout it gives (which room lies where, over or under which, the ravine's floor below the hills,
the caverns under the overhang and the ledge, the crevice down from 107805, the shelf and the wide ledge), placed so the subarea joins the
forest south as the main landmass: each entrance's compass way meets its room as a neighbour, ways up/down stacked or on a face as the words
say, storeys kept apart. Hand entries with provenance (spaces.json via tools/place_by_hand.py), undo kept; the found refresh and a bake after.
The user looks at the result.

## Edit and acceptance

Batch / shared handoff: with MAPEDIT.63 in the next map-edit batch (a reading first; Opus reader)
Edit / owned layer entries: the place reading's file (data/overlays/readings*), spaces.json hand positions/storeys
Dependencies / unresolved choices: the reading decides; open questions to the user before laying out

### Open questions (mapedit8, 2026-10-18)

1. **The ravine floor: beside, or a storey under the hills?** Every ravine room (107790, 107791, 107792, 107793, 107795,
   107804) is SUNDEATH, open to the sky between rock faces, and its ways up run along the ground ("follows the downwards
   slope of a ravine towards the south", "The crevice leads down into a ravine to the north"). Laid here beside the hills
   on storey 0, squeezed to half-depth rows between the Steep Hillside (west) and the shelf and the outcropping (east),
   its depth left to the land (elevation). The other reading puts the floor a storey under the hills (storey -1),
   full cells under the hills' rooms: more room, but the window then hides the hills from the ravine and the ravine
   from the hills. Laid out with the first (closer to the standing rule: outdoor heights by land, not storeys).
2. **The orc caverns: instance, or in place under the hill?** The eight caverns (cave:mume:254416, 107794-107802) stay
   the instance the rules found, its mouths on the ledge's west side (the anchor, 107803 west to 107802) and on the
   ravine floor's east side (107793 east, 107795 east, side entrances), as the dry cave and the quarry cave were made
   instances (MAPEDIT.51, MAPEDIT.60). Drawn in place they would be storey -1 rooms under the shelf and the outcropping.
   Kept as the instance.
3. **Two long rooms.** The entrances fix the hills' block at both ends (107779 north of 107778, 107786 north of 106369)
   while the ravine needs the rows between: the Steep Hillside 107779 ("a rock face can be seen, stretching southwards")
   and Deep in Mirkwood 107786 are drawn three cells long north-south. Squeezing the hills' rows instead would make
   every hills room half a cell deep.

## Result and handoff

Status then: laid out on branch height/mapedit8-hills (2026-10-18); the found refresh and a bake still to come (the
designated writer), then the user's look in the game.

**The reading.** One reader (claude-opus-5-5, the mapedit8 sub-worker) read all 31 rooms together:
`docs/tasks/backlog/mapedits/MAPEDIT.64-reading.json` (prompt pr-1, bundle hash 560a9d81a7a7). The rooms are no one
found space (the hills and the ravine are world rooms, the caverns cave:mume:254416, the Hidden Gate the goblin tunnels
cave:mume:14091629), so the bundle was made with `tools/place_reading.py prepare/check/store` against a scratch copy of
found.json holding one made-up space `place:hand:windswept-hills` of the 31 rooms; the reading is kept here and not in
data/world/readings/places/, since `restamp` would fail a space the found layer does not have. It passed `check`.
What it reads: bare windswept hills over the Mirkwood's north edge; the Windswept Hills at the foot of the western slope;
the Flat Shelf of Rock south of them standing over the canopy, with a one-way drop to the Wide Ledge on the hill's
face, which climbs down to the black moss; the ravine trail running down south and west from the Windswept Hills to a
ravine floor shut in by rock faces, climbing south again up the crevice to the forest's edge; the orc caverns under an
overhang on the ravine's east side, running back to the ledge's door; the Hidden Gate behind a boulder door west of the
ravine floor.

**The layout** (world frame, storey 0 for every room; `at` the rectangle's middle in cells, north +y):

| Room | Name | MMapper cell | New middle / storey / size | Exits |
|---|---|---|---|---|
| 107779 | Steep Hillside | 543,-69 | 542,-75 / 0 / 1x3 | s 107778 (entrance) meets; e meets |
| 107780 | Stony Hills | 544,-69 | 543,-74 / 0 / 1x1 | e, w meet |
| 107781 | Forested Hills | 545,-69 | 544,-74 / 0 / 1x1 | e, w meet |
| 107782 | Forested Hills | 546,-69 | 545,-74 / 0 / 1x1 | e, w meet |
| 107783 | Mirkwood Forest | 547,-69 | 546,-74 / 0 / 1x1 | e, s, w meet |
| 107785 | Cocoons Hanging in the Dark | 548,-69 | 547,-74 / 0 / 1x1 | s, w meet |
| 107784 | Deep in Mirkwood Forest | 547,-70 | 546.25,-75 / 0 / 0.5x1 | n, e, w meet |
| 107786 | Deep in Mirkwood Forest | 548,-70 | 547,-76 / 0 / 1x3 | n, w meet; s 106369 (entrance) meets |
| 107787 | Mirkwood Forest | 546,-70 | 545.75,-75 / 0 / 0.5x1 | e, w meet |
| 107788 | Windswept Hills | 545,-70 | 544.5,-74.75 / 0 / 2x0.5 | e, s meet; down 107790 beside (south-west, along) |
| 107789 | On a Flat Shelf of Rock | 545,-71 | 545,-75.5 / 0 / 1x1 | n meets; down 107803 beside (its south face, a drop) |
| 107803 | On a Wide Ledge | 546,-72 | 545,-76.75 / 0 / 1x1.5 | w the caverns' mouth (instance); down 107708 beside (south, a climb down the face) |
| 107790 | Top of a Narrow Ravine | 544,-71 | 544,-75.25 / 0 / 1x0.5 | s meets; up 107788 beside (north, along) |
| 107791 | In a Narrow Ravine | 544,-72 | 544,-75.75 / 0 / 1x0.5 | n, w meet |
| 107792 | At the Bottom of a Ravine | 543,-72 | 543,-75.75 / 0 / 1x0.5 | e, s meet |
| 107793 | At the Bottom of a Ravine | 543,-73 | 543,-76.25 / 0 / 1x0.5 | n, s meet; e caverns (instance), w Hidden Gate (instance) |
| 107795 | In a Narrow Ravine | 543,-74 | 543,-76.75 / 0 / 1x0.5 | n, s meet; e caverns (instance) |
| 107804 | Bottom of a Crevice | 543,-75 | 543,-77.25 / 0 / 1x0.5 | n meets; up 107805 (entrance) beside (south, along) |
| 107494 | Outcropping above a Ravine | 544,-77 | unchanged | s 107493 (entrance) meets; e the deathtrap |

Not moved: the entrances 107778, 107805, 107493, 106369 and every forest room; the caverns and the Hidden Gate (rooms of
their instances); the deathtrap Ravine Walls 109082 (not drawn). Every compass way inside and at the four entrances
meets. What `check` lists as not meeting (18), each explained: the four ways up and down laid beside their rooms as the
words run them along the ground or down a face (107788/107790, 107789/107803, 107803/107708, 107804/107805, the last
three twice where both rooms are listed); the instance crossings (107793 e/w, 107795 e, 107803 w and their far ends),
as before the edit; and the forest's own beside ways 107493/106358 and 107778/107753, untouched.

Heights are not set by this edit: the ravine floor and the caverns' mouths lie lower than the hills by the reading
(level -1), the shelf about level with the canopy; that is the land's (the height field's) to give.

**Arrows** (`tools/arrow_census.gd`, /home/aza/mume/storage/height-field/mapedit8/hills_arrows_{before,after}.json):
among the subarea's 31 rooms 4 before (107778 n, 107779 s, 107786 s, 107803 down), 0 after; the instance crossings 8
before and after. The whole map: 331 arrows before, 326 after.

**Provenance.** `tools/place_by_hand/mapedit64_windswept_hills.json` (tag `mapedit64-windswept-hills`), 18 rooms'
position lines (and 13 sizes) in data/overlays/spaces.json, each with the user's words and the room's reason.

**Undo.** Take the spec's rooms out of the spec (or delete the spec) and run `MUME3D_MAP=... python3
tools/place_by_hand.py apply` on it again (an apply first strips every line tagged with the spec's name), or
`git revert` the commit.

**Checks run.** `tools/place_reading.py check` and `store` (passed); `tools/place_by_hand.py apply` and `check` (the 18
explained above); the arrow census before and after; `tools/quick_gate.sh architecture_smoke`. Not run: the found
refresh (found.json has its designated writer), a bake.

### 2026-10-18 mapedit8
Found refresh and the release bake done (718711e9f); 109082 Ravine Walls (deathtrap) put a storey under its cell, which 107803 now covers (local_spaces_smoke warning gone). Capture: storage/height-field/mapedit8/captures/windswept-hills.png. Status: needs-verification.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
