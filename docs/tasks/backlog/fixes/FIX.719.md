---
id: "FIX.719"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
parent: "FIX.716"
closed: "2026-12-12"
---

# FIX.719 — Stacked storey plates flicker: an up/down pair laid on one footprint draws two plates at one floor (122 rooms, 48 clusters, B8 census plate_vs_plate)
## Goal and scope

Found by the B8 two-surfaces census (tools/two_surfaces_census.py, class plate_vs_plate; caves/b8-one-owner): 122 rooms in 48
clusters have plates of different rooms at one centre and one floor. Every cluster looked at is a stair or storey pair of one building
(plate edge up/down) that layout lays on one footprint: 5994 with 17767-17771 and 5993 (a Numenorean tower at (344.5,-65.5), f 8.3672),
12590/12591, 16929/17190; 3175/3176 and 2426-2428 (one cell split into sub-rooms whose 8x5.3 plates overlap). Not vacated cells
(FIX.442): the plate pass draws one plate per room at the cell's floor, with no storey offset and no merge of a pair.

## Acceptance

- One surface per place: a storey pair on one footprint draws one plate (or the upper one stands at its storey with its own
  thickness); plate_vs_plate 0. A design choice (merge vs storey offset) first.

## Validation

python3 tools/two_surfaces_census.py --world <baked world> (plate_vs_plate), then a live look (flicker shows only live).

## Decisions and evidence

Block B8 (docs/tasks/blocks/BLOCKS.md); FIX.674 is the same family.

2026-11-30 dry run (Caves, read-only, main's world): 115 room pairs. 43 are joined by an up/down exit, all in FIX.716's
under-1-unit set with rise 0.00 (5994-17767, 12590-12591, 16929-17190, 6561-6563 ...): parent FIX.716 (Cities, FEAT.272): the
shared lift rule (elevation solve / space layout) fixes them. The other 72 (36 joined by a level exit, 36 with none) are mostly
separate places packed onto one footprint (2426-2428, 3175/3176, 2479-2482, 3161/3162, 7407/7447): never merged (the Coordinator,
2026-11-30: no room loses its plate). Order: FIX.716's lift lands, the census is re-run, the leftover becomes a B8 footprint rule
(one owner per part of a cell). No code here before that.

2026-11-30 census correction (Caves, tools only): the census counted a miniature's terrace as several surfaces. surface.json `terraces` (bake/miniature_levels.py)
lay the rooms of one miniature side by side on ONE plate at `level`, no tilt, on purpose (619/762 at 25.5781, 5994/17767 at 8.3672, 12590/12591 at 0.8472);
a surface.json plate is a land-shaping input and RoomGround's clip area, not a drawn mesh, and the game draws a room's floor at heights.json `stand`
(LayoutLand.baked_floor). two_surfaces_census.py now counts terrace members as one surface (also in pad_vs_plate) and compares a plate at `stand` where
it differs from `floor` (44 rooms). On main's world plate_vs_plate 122 -> 10 rooms (terraces alone: 10; stand alone: 62), pad_vs_plate 134 -> 3. So the 38
were terrace members, not a bake fault, and so were most of the other 72 (2426-2428, 3175/3176, 2479-2482, 3161/3162 ...). What remains is 5 clusters,
the footprint rule after FIX.716: 7407/7447, 7408/7410/7448/116024, 107061/107062, 119885/119889. A live look at 5994/17767, 619/762, 12590/12591 decides
whether a client-side flicker remains where the census no longer sees a bake fault (the game draws every room's floor at its stand).

2026-12-01 (Caves, read-only, main 91e51f7a3's world): plate_vs_plate is still 10 rooms, the same 4 clusters, every pair `rock`
class at gap 0.0 (one floor): 7407/7447 and 7408/7410/7448/116024 (Under an Overhang, f 28.72, centres 1-2 units apart),
107061/107062 (Cobwebbed Tube, f 7.68, 0.75 apart), 119885/119889 (An Open Cavern / A Foetid Lair, f 54.19, 0.75 apart).
Not storey pairs (FIX.716 does not reach them): neighbouring cave rooms squeezed closer than their plates' size. They can
show only where the two rooms' rock differs (tint or finish); same class at one height is otherwise one look. The rule
stays the B8 footprint rule (one owner per part of a cell: each plate clipped to its own half towards a neighbour); a live
look at 107061 or 119885 decides whether it is worth a bake. Decided by the Caves track (the user asleep): no code now.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: d9075d8a25 FIX.796 step 4 one surface registry rank; record: Caves decided no code now
