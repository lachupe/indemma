---
id: "MAPEDIT.72"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
legacy_id: "MAPEDIT.72"
owner: "unassigned"
closed: "2026-11-15"
---

# MAPEDIT.72 — Rivendell compacted in three dimensions after the legend homes

## Request

Request: the user, 2026-10-18, verbatim, after the 55 legend homes of Rivendell (MAPEDIT.71): "Ok, get rid of all of them, hide
them and then try to shrink the geometry of the city in all 3 dimensions."
Rooms / stable keys: Rivendell's instance frame patch:mume:10085070 (147 rooms drawn in it, with its miniatures: keep:105226, the
Private Stair stack:mume:8585124, house:8032, house:mume:14818248>99001, Magica's house:mume:16630917); the per-room table below.
Expected result: the legend homes stay out of the frame (MAPEDIT.71, tools/place_by_hand/mapedit8_legend_homes.json, unchanged);
the columns, rows and levels that only they held are closed up, every remaining room's ways meeting as before or better.
Linked: MAPEDIT.33 (Rivendell's arrows and jumps; its spec rivendell_mapedit33.json is not touched), MAPEDIT.71 (today's Rivendell
edits and the legend homes).

## Reading

"get rid of all of them, hide them": done by MAPEDIT.71's legend homes (no cell, a door in the entering room's side). "shrink the
geometry of the city in all 3 dimensions": close up the empty columns and rows of Rivendell's frame and the levels that only the
homes needed, moving whole blocks so that their own ways keep meeting, and stretching a room only where it closes a gap to its
neighbour. Kept as placed: the user's 8045 east of 8013 (now 2 cells, shrinking back from 5), 7990 south of 8013, 114395/114396
sharing one cell, 97059 east of 8044 (moved with 8044's block: a whole-block shift), 8037's three cells (MAPEDIT.33), the
Bruinen's river rooms (20660, 7988, 7987, 8030), the Last Homely Home's floors (storey -1 with 8050 Stairway, MAPEDIT.33's lines)
and the pavilion (105219 and the keep, moved in plan as one with their levels kept).

## Edit and acceptance

Batch: mapedit8 (height/mapedit8). Frame: patch:mume:10085070. Spec: tools/place_by_hand/rivendell_compact.json (39 position
lines), applied LAST of Rivendell's specs:
`MUME3D_MAP=/home/aza/mume/adra.xml nice -n 19 python3 tools/place_by_hand.py apply tools/place_by_hand/rivendell_compact.json`.
It rewrites three other specs' lines, noted `superseded` there: 8045 and 97059 (mapedit8_extras.json), 8056 (rivendell.json).

- x, west: the west trails' block (the paths down from the High Moors on storeys -2..0, 8044 and 97059, 8036, the bridge 8035)
  two cells east into columns 389-390 (Nain's Chamber and the Dwarven Council's): two is the most before 97059 meets the Pet
  Stand 8043's cell. The Meeting of the Trails 8036 three cells wide (388.5..391.5): its east way now meets 8037 (it jumped four
  cells).
- x, east: the fields' block (8020, 8021, 8034, 8033, 8029, the ledge 8028, the gorge path 8027, the Outcrop 8026; the miniatures
  on 8020 and 8033 follow their anchors) three cells west into columns 399-401; Path to the Fields 8045 from 5 cells to 2
  (397.5..399.5), still between 8013 and 8034. Four cells would put the 99001 miniature west of 8020 into Guards' Office 114395.
- y, the residency street 101336..101335 (rooms of the world between its homes' doors) from row -21 to row -25 and three cells
  east; 101329 two cells deep (rows -26..-25), so its south way meets 8044 (five rows before). Rows -22..-24 held only homes.
- y, north: the Bees' Garden 105226 (keep:105226's anchor) with 110004 and 110005 fifteen rows south; the keep (the Northern
  Last Homely Home, the pavilion, the gardens, the two bridges) follows it at its own levels. Rows -1..-15 of storey 0 held nothing
  but the Hall of Fire. With its anchor 16 or 17 rows south the keep's fit still stopped at 15 (Magica's Balcony 96873, Gazebo
  96872 in row -23), so 15 keeps the anchor where it stood beside the keep.
- z: the Hall of Fire 8056 from (396.25,-12.25, storey 0), where FIX.52's line left it when the house moved to storey -1, to the
  south half of the cell north of the Grand Hallway 8051 (396,-26.25, storey -1): its south way meets 8051 (Elrond's Suite 103176
  of the Private Stair stands upstairs over that cell). No other level was the homes' alone: storey 1 is Magnolia's Look-Out 8066
  (8065's way up), storey 0 the moors' rim rooms, the keep and Magnolia's rooms over the house; the miniatures' levels (Magica's
  three, 8032/17950, 99001/99002, the Private Stair) are their rooms' own ups and downs.

Measures, taken again on the legend homes round's layer (3a51a6ca7, 86 homes; Rivendell's frame unchanged by it) (arrow census tools/arrow_census.gd and tools/place_by_hand.py check, the shipped layers, adra.xml):

| measure | before | after |
|---|---|---|
| bounding box x | 384.5..406.5 (22 cells) | 386.5..403.5 (17) |
| bounding box y | -32.5..-0.5 (32 rows) | -32.5..-15.5 (17) |
| storeys | -2..1 (4) | -2..1 (4) |
| box volume (cells) | 2816 | 1156 |
| cells taken by rooms (plan cells) | 146 (108) | 145 (104) |
| arrows among Rivendell's 147 rooms (whole map) | 0 (312) | 0 (312) |
| far ways inside the place (census "inside") | 22 | 16 |
| ways that touch | 292 | 298 |
| exits within the frame that do not meet (check) | 27 | 21 |
| stale lines | 0 | 0 |

Ways that now meet: 8036-8037, 8044-101329, 8051-8056 (each both ways). Rooms outside the frame moved: none.

Moved rooms (middle of the rectangle, storey of the frame, size when not 1x1; "line" = a position line of this spec, "with its
anchor" = a miniature's room drawn with its anchor):

| room | name | before (middle, storey, size) | after | how |
|---|---|---|---|---|
| 7993 | Path through Some Trees | (388,-30,-1) | (390,-30,-1) | line |
| 7994 | A Sloping Path | (387,-30,-1) | (389,-30,-1) | line |
| 7995 | Steeply Sloping Path | (386,-30,-1) | (388,-30,-1) | line |
| 7996 | Top of a Steeply Sloping Path | (386,-30,0) | (388,-30,0) | line |
| 7997 | Bottom of a Steep Path | (386,-30,-2) | (388,-30,-2) | line |
| 7998 | Meeting of the Paths | (387,-30,-2) | (389,-30,-2) | line |
| 7999 | Twisting Path above a Pine Forest | (386,-28,-1) | (388,-28,-1) | line |
| 8000 | Steep and Twisting Path | (385,-28,-1) | (387,-28,-1) | line |
| 8001 | Top of a Treacherous Path | (385,-28,0) | (387,-28,0) | line |
| 8002 | Path Winding through a Pine Forest | (386,-28,-2) | (388,-28,-2) | line |
| 8003 | Track on the Outskirts of a Pine F | (387,-27,-1) | (389,-27,-1) | line |
| 8020 | Vineyards | (403,-28,-2) | (400,-28,-2) | line |
| 8021 | Fields | (404,-28,-2) | (401,-28,-2) | line |
| 8026 | On a Huge Outcrop of Rock | (406,-29,0) | (403,-29,0) | line |
| 8027 | Rocky Path through a Gorge | (406,-29,-1) | (403,-29,-1) | line |
| 8028 | A Rocky Ledge by the River | (405,-29,-1) | (402,-29,-1) | line |
| 8029 | Path by the River Bruinen | (405,-29,-2) | (402,-29,-2) | line |
| 8031 | Hall of Swords | (404,-30,-2) | (401,-30,-2) | with its anchor (house:8032) |
| 8032 | Hall of Crystal | (404,-31,-2) | (401,-31,-2) | with its anchor (house:8032) |
| 8033 | Fields | (404,-29,-2) | (401,-29,-2) | line |
| 8034 | Fields | (403,-29,-2) | (400,-29,-2) | line |
| 8035 | Gracefully Arched Bridge | (387,-29,-2) | (389,-29,-2) | line |
| 8036 | Meeting of the Trails | (387,-28,-2) | (390,-28,-2) 3x1 | line |
| 8044 | Trail through a Pine Forest | (387,-27,-2) | (389,-27,-2) | line |
| 8045 | Path to the Fields | (400,-29,-2) 5x1 | (398.5,-29,-2) 2x1 | line |
| 8056 | Hall of Fire | (396.25,-12.25,0) 0.5x0.5 | (396,-26.25,-1) 1x0.5 | line |
| 17785 | Overgrown Track at a Valley Edge | (386,-27,-1) | (388,-27,-1) | line |
| 17786 | At the Top of a Valley | (388,-30,0) | (390,-30,0) | line |
| 17950 | The Domed Chamber | (404,-31,-2) | (401,-31,-2) | with its anchor (house:8032) |
| 18155 | A Temporary Shelter | (386,-27,-2) | (388,-27,-2) | line |
| 97059 | Entrance Hall | (388,-27,-2) | (390,-27,-2) | line |
| 99001 | The Entrance Hall | (402,-28,-2) | (399,-28,-2) | with its anchor (house:mume:14818248>99001) |
| 99002 | Megazz' Magic Study | (402,-28,-2) | (399,-28,-2) | with its anchor (house:mume:14818248>99001) |
| 101329 | Path Bordered by Pine Trees | (386,-21,-2) | (389,-25.5,-2) 1x2 | line |
| 101330 | Path Bordered by Pine Trees | (387,-21,-2) | (390,-25,-2) | line |
| 101331 | Path Bordered by Pine Trees | (388,-21,-2) | (391,-25,-2) | line |
| 101332 | Small Park among the Vineyards | (389,-21,-2) | (392,-25,-2) | line |
| 101333 | Path Bordered by Pine Trees | (390,-21,-2) | (393,-25,-2) | line |
| 101334 | Path Bordered by Pine Trees | (391,-21,-2) | (394,-25,-2) | line |
| 101335 | Steep Path through the Vineyards | (392,-21,-2) | (395,-25,-2) | line |
| 101336 | Clearing among the Pine Trees | (385,-21,-2) | (388,-25,-2) | line |
| 103763 | The Bedroom | (402,-27,-2) | (399,-27,-2) | with its anchor (house:mume:14818248>99001) |
| 105219 | White Platform with a Pavilion | (394,-6,0) | (394,-21,0) | with its anchor (keep:105226) |
| 105220 | An Overgrown Archway | (395,-6.25,0) 1x0.5 | (395,-21.25,0) 1x0.5 | with its anchor (keep:105226) |
| 105221 | The High Garden | (396,-6.25,0) 1x0.5 | (396,-21.25,0) 1x0.5 | with its anchor (keep:105226) |
| 105222 | The Northern Last Homely Home | (394,-5,0) | (394,-20,0) | with its anchor (keep:105226) |
| 105223 | In the Pavilion Gardens | (395,-5,0) | (395,-20,0) | with its anchor (keep:105226) |
| 105224 | Winding Building | (396,-5,0) | (396,-20,0) | with its anchor (keep:105226) |
| 105225 | Northern Entrance of the Last Home | (397,-5,0) | (397,-20,0) | with its anchor (keep:105226) |
| 105226 | The Bees' Garden | (399,-4,0) | (399,-19,0) | line |
| 105227 | Path towards the Northern Part of  | (397.25,-6,0) 0.5x1 | (397.25,-21,0) 0.5x1 | with its anchor (keep:105226) |
| 105228 | A High, White Bridge | (396,-1,0) | (396,-16,0) | with its anchor (keep:105226) |
| 105229 | The Curving Bridge | (397,-1,0) | (397,-16,0) | with its anchor (keep:105226) |
| 105252 | Finglorion's Hidden Workshop | (398,-6,0) | (398,-21,0) | with its anchor (keep:105226) |
| 105253 | Arcanum's Branch | (397,-6,0) | (397,-21,0) | with its anchor (keep:105226) |
| 109999 | Zagabah's Parlour | (393,-5,0) | (393,-20,0) | with its anchor (keep:105226) |
| 110000 | Dhufa's Hideout | (394,-4,0) | (394,-19,0) | with its anchor (keep:105226) |
| 110001 | Cottage in the Pavilion Gardens | (395,-4,0) | (395,-19,0) | with its anchor (keep:105226) |
| 110002 | Enclosed in the Vinework | (395,-5.75,0) 1x0.5 | (395,-20.75,0) 1x0.5 | with its anchor (keep:105226) |
| 110004 | Eur's Chamber | (399,-3,0) | (399,-18,0) | line |
| 110005 | Cashel's Entwined Cottage | (400,-4,0) | (400,-19,0) | line |
| 110067 | Elianith's Garden | (395,-7,0) | (395,-22,0) | with its anchor (keep:105226) |
| 110068 | Small Temple for Elbereth | (396.75,-6,0) 0.5x1 | (396.75,-21,0) 0.5x1 | with its anchor (keep:105226) |
| 110069 | Elsurion's Chamber | (395.75,-5.75,0) 0.5x0.5 | (395.75,-20.75,0) 0.5x0.5 | with its anchor (keep:105226) |
| 110070 | Ivy-draped Balcony | (396.25,-5.75,0) 0.5x0.5 | (396.25,-20.75,0) 0.5x0.5 | with its anchor (keep:105226) |
| 110118 | Chamber of Lightning | (396,-4,0) | (396,-19,0) | with its anchor (keep:105226) |
| 110119 | The Tower of the North | (397,-5,0) | (397,-20,0) | with its anchor (keep:105226) |
| 110120 | Day's Laboratory | (397,-4,0) | (397,-19,0) | with its anchor (keep:105226) |
| 110148 | Sylvari's House of Meditation | (396,-5,0) | (396,-20,0) | with its anchor (keep:105226) |
| 110154 | Ravonor's Sylvan Abode | (398,-5,0) | (398,-20,0) | with its anchor (keep:105226) |
| 115199 | Old Hive | (399,-5,0) | (399,-20,0) | with its anchor (house:105226>115199) |
| 119851 | Akz's Magical Quarter | (397,-4,0) | (397,-19,0) | with its anchor (keep:105226) |

Undo: drop the rooms from tools/place_by_hand/rivendell_compact.json and apply it again (it takes out every line it wrote), then
apply tools/place_by_hand/mapedit8_extras.json and tools/place_by_hand/rivendell.json again for 8045, 97059 and 8056's old lines
(and drop their `superseded` notes).

Left: the ways that still do not meet in the frame (21): Hunter's Guild 115621 with 8010 (diagonal) and with 105227 (the keep's
Path towards the Northern Part, storey 0 over the courtyard), Magica's Relaxation Room 96871 with its Balcony 96873 and Gazebo
96872 (storey 0, three rows north), 8020 up to 101335 (MMapper's long way down from the street), 8029-8030 (the Bruinen room
kept), 8037 up to 8050 (MAPEDIT.33's), the Graceful Archway 105212 east to the pavilion 105219 (storey -1 against the keep's 0),
105225-105226 beside the keep, the two bridges' ways down. 8045 stays 2 cells, not 1 (the 99001 miniature). Columns 390-391 south
of row -28 stay empty (between the bridge and the house's yard; nothing to pull together there without moving the house).
Stale lines left by others: rivendell.json's 97480 and 97481 lines in this frame (now legend homes' rooms), not touched.

## Result and handoff

Geometry acceptance: headless: as the table; 0 stale, no arrows, no room outside the frame moved.
Focused checks: overlay_source_smoke ok, architecture_smoke ok; big_places_smoke has the same three failures before and after
(the Ravine Walls cell and the Hall of Fire's homes, Ankor's Bower / Aiddar's Bedchamber / Galadon's Sanctum, now legend homes:
MAPEDIT.71's, for its owner).
Found refresh: not needed (hand lines only).
Visual acceptance: not inspected; the user in the game (the Hall of Fire's half cell under Elrond's Suite, 8036's three cells,
101329's two cells, the keep fifteen rows nearer).
