---
id: "FIX.616"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.616 — Buildings without walls: every building room walled on its sides with no exit (census + roofless buildings)
## Goal and scope

The user, 2026-11-22: "Main ticket for miniatures missing walls complained because buildings lacked walls, btw. Not rocks or something."
Key tickets: MAPEDIT.953, 970-976, 900, 857, 822, 1143-1145, 603 (most show walls on main 4b17906d8 by earlier landings). The rule
(docs/decisions, memories "building and city walls", "special room owns its sides"): every building room's side with no exit carries
its own wall; a door or arch only where an exit is; a city wall is an extra ring; a special model room owns its sides. Make it true
everywhere, not only at the reported rooms. Owned: tools/found_gd/rooms/settlements.gd (roofless_building(), walled_building()), map_presentation.gd (boundary(), closed_kind()),
tools/found_gd/edges/kit_face.gd (outdoors(), roofed_side(), of()'s eased rule), tools/place_walls_census.py --buildings.

## Acceptance

- Every side with no exit of a building room (INDOORS by the map, in any frame: miniature, town, village, instance, a house on the land)
  carries a wall: a kit's room-high wall, its twin's on the line, or the city's own; never only rocks, thickets, trees or nothing.
- Kept open by rule: open places of a building under the sky (a tower's top, battlements, flets, decks, gardens, yards, a deathtrap's fall).
- Census: `python3 tools/place_walls_census.py --buildings` lists the no_wall sides by cause.

## Validation

tests/edge_kinds_smoke.gd (roofless_buildings(), the eased rule), tests/test_place_walls.py (Buildings), quick_gate. NEEDS BAKE (edges + sides):
the edge bake writes `outdoors_*`, `kit_*` and `eased`; the sides read them.

## Decisions and evidence

Census on main 4b17906d8's bake (arch, storage/tmp/bwalls/before/buildings.tsv). The old place census left out every building on the land
at its own cell (the edge table lists only moved rooms: 444 sides); now counted. 6975 sides with no exit of 2684 building rooms:
wall 6482, wall_gap 19 (the layout's twins), no_wall 474. By kind: portal 4214/0/241, house 913/19/169, legendhome 636/0/20,
miniature 494/0/29, hidden 225/0/15. The no_wall sides by cause:
- 400 sides of 137 rooms "open sky, an open place": INDOORS rooms the sky rule draws open that are no building (tower tops, battlements,
  flets, decks, gardens, yards, courtyards, deathtraps' falls). Kept by rule.
- 61 sides of 22 rooms "open sky, names a building": CAUSE 1. A ruin, a roofless house, a sun-flagged hut or stable (SUNDEATH or a stated
  outdoor environment) was taken by Fable E2/FEAT.67 S4 B4 for no building at all: boundary() closed nothing, KitFace.outdoors() made its
  sides the land's course, so rocks and thickets stood where its walls belong (Dilapidated Hut 105771, Humble Home 9547, Inside the Stables
  17795, A Roofless Building 98916, Ruined Hut 113742, Collapsed Barn 11106, In a Watchtower 9196, Demolished House 121513, Ground Floor of a
  Ruined Tower 15698, Ruined Farmhouse, Ruined Cottage, Watchroom 37499, South Tower 18817, ...).
- 4 sides "course" under a roof: CAUSE 2. KitFace.of() dropped the kit wall wherever the ground eases across a side (S4 B4, meant for a
  climb left as a slope), also on a closed side with no way: Inside an Old Windmill 113703 north / By the Millstones 113704 south, In a Tree
  House 1983 south, Hideout inside a Tree 109988 north; the bake laid rocks and thickets inside the room.
- 4 sides "model" (Prancing Pony Inn 117079 east, Base of a Decaying Tower 117950 east/south/west): held for a way-in model's room (the
  special room owns its sides); 117950 is roofed and bare inside on the picture: left, a per-place look (not this class).
- 4 "bridge" (covered bridges, the bridge's parapet) and 1 "mouth" (5704): stated reasons, kept.

Fix (code, NEEDS BAKE):
1. Settlements.roofless_building(): INDOORS by the map, not is_indoor(), no deathtrap, not up a tree, its name a building's
   (ROOFLESS_BUILDING_NAMES) and no open place's (ROOFLESS_OPEN_NAMES). walled_building() = is_indoor() or that. Its sky stays open (no
   roof, the sun); its sides are a building's: boundary() and closed_kind() close them in stone, KitFace.roofed_side() gives cause
   `building` (room-high kit wall, the ruined kit for a ruin), KitFace.outdoors() is false (no land course). Probe on the real map
   (headless, branch code): exactly the census's 22 rooms; 61 sides stone/building, Watchtower 9550's 4 stone with no kit (it stands up a
   tree: KitFace.of() lays nothing aloft), so a room up a tree is left out of the rule: 21 rooms, 57 of the 61 census sides walled.
2. KitFace.of() leaves a side to the eased ground only where a way crosses it (way_between()); annotate() marks `eased` only on an edge
   with a way. 59 closed eased edges on today's table (the 4 building sides above among them). Probe: 113703 north, 113704 south, 1983 south, 109988 north now cause `building`.

Pictures before (off screen, arch storage/tmp/bwalls/shots-before, main 4b17906d8): 105771 north, 9547 north, 17795 south, 98916 east,
121513 south, 15698 west, 11106 south: rocks, thickets and boulders where the wall belongs, a low wall far behind; 9196 north a bare
timber floor's edge; 113703 north rocks and a thicket under the windmill's roof; spot checks of walled miniature rooms (101818 east,
119395 east, 18804 north) show whole walls. After-pictures wait for the landing bake (no bakes from this session).

## Handoff / resume

Updated: 2026-11-22 CET
Commit: see branch fix/building-walls
Implemented: buildings' census; roofless buildings walled; eased closed sides keep their wall
Validation: quick_gate PASSED on arch at 3fbbb9bb8 (4 smokes incl. edge_kinds_smoke, 67 python modules incl. test_place_walls)
Next action: land with a bake (edges + sides); pictures of the 22 rooms and the windmill after; census again (expect no_wall 474 -> about 413: the 400 open places, Watchtower 9550 up a tree, the model, bridge and mouth rows)
Blockers / unverified: after-pictures need the landing bake
