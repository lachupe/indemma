# Map edit batches, 2026-11-14

The user's walk of 2026-11-13 filed 113 in-client requests (`mrequest`), imported as MAPEDIT.599–711 (one ticket per
request, raw files kept). This page groups them by place and issue so a worker takes one group as one batch
([the batch workflow](../agent-workflow.md#small-map-edits-in-batches)). Class bugs that many requests share are filed as
FIX tickets; their MAPEDITs close with the fix.

## Class fixes first (they close many requests at once)

| Ticket | Class | MAPEDITs it covers |
|---|---|---|
| FIX.496 | A side drawn open where the room has no exit | 622, 624, 625, 626, 627, 630, 636, 641, 656, 677, 690, 696, 703 |
| FIX.497 | Character stands underwater | 645, 682 |
| FIX.498 | Mobs listed under Missing | 654, 679 |
| FIX.499 | A named cliff, scarp or hill not drawn (Drawn/Missing disagree) | 646, 652, 653, 655, 661, 674, 704, 705 |
| FIX.490 | Hedges drawn as green mounds; doubled thin trail | 678, 681 |
| FIX.493 | Deathtrap exits drawn as rooms | (Zirakzigil) |
| FIX.495 | Bridge ends blocked by terrain | (118738) |
| FIX.491 | Bridges drawn twice | (5549, 34275) |
| FIX.492 | Secret rock-heap exits that do not hide | (15257) |

## Batches by place

1. **Fornost castle and town: miniatures, room sizes, walls.** 599, 600, 601, 602, 603, 604, 605, 607, 608, 609, 610, 611,
   615, 616. Several ask to drop a miniature and place rooms at full size 1 cell over (604 "move this room 1n, where it
   belongs"; 609 "to enable all other tickets" squeeze 119654 + 1e + 2e into the south rooms; do 609 first).
2. **Road to Fornost / Fornost's countryside (116xxx–118xxx): instances, entrances, positions.** 606, 617, 618, 619, 620,
   621, 623, 628, 629, 631, 632, 633, 634, 635, 637, 638, 639, 640, 642, 643, 644. Repeated pattern: the object the words
   name is the neighbouring room (635 "the mill is the room to the west"; 632 hut already in the east room; 634 farm, not a
   tower icon).
   State 2026-11-14 (arch worker, branch mapedit/batch2-fornost-road): 19 fixed (spec hand_20261114_fornost_road.json,
   HS.666, two fissure sites, one rock side line, the camp of mapedit28 an instance); 619 (battlement model) and 638 (woods
   density, a look rule) back open. The spec takes over arrow census A052 (116924/116937): apply it after arrows.json.
3. **Midgewaters scarp: heights misread.** 646–653, 655, 661, 662, 663, 664, 665, 666, 667. The user: the scarp/plateau is
   north and east and high, the trail rooms are lowland by the marsh (646 "this whole area appears to be fully misread").
   Mostly FIX.499 plus hand heights; rope bridge 3474/3475 (663, 665).
4. **Old East Road / South Downs: hills, forest, open land.** 670, 673, 675, 676, 680, 686, 687, 688. South Downs read as
   sandy dunes (670) and hills missing south/west; empty patches to fill with forest/hills (680); canopy over 5183/114450
   (orcs rest from the sun: 686, 687).
5. **Ruined Númenórean castles and forts (one look family).** 668 (Dúnadan mansion model), 669 (3425 archway missing),
   671, 672 (4574/4598 citadel ruins + cellar instance), 683, 684, 685 (5045–5049 castle, ruined Númenórean floor),
   691 (5284 ruined tower, several storeys), 706, 707, 708 (5567–5583 ruined fort with gate, by the Last Bridge).
   Needs models: ruined Númenórean castle walls/gate, battlements (619), Dúnadan mansion → docs/model-requests.md.
6. **Caves, cellars and the stoor village (5400–5494, 99390, 75956).** 689, 692, 693, 694, 695, 697, 698, 699, 701, 702.
   Instance boundaries: 5400 with E, EN, EEN, EE, EES (693) and the pool (694); the stone staircase as a stair of rooms
   (697, 698); the stoor village as its own instance shown as an icon (699); 5494 placed in the world (702); 75956 cellar
   ground missing again (692, see FIX.480).
7. **Lost Trail battlefield (17752–17755).** 657, 658, 659, 660: a landmark battlefield with many bones and scarred armour,
   no trees, rooms lowered under the plateau to the west.
8. **Moria and the Redhorn.** 709 (34062 archway west without walls), 710 (16350 character sinks coming from above),
   711 (16350 stair and gate 30% smaller).
9. **Single requests.** 700 (5443 no exit north drawn), 614, 612, 613 (102570–102593 ruins missing walls), 677 (east not
   an exit, also FIX.496).

## Order

Class fixes FIX.496–499 first (P1, each closes several requests), then batches 1 and 3 (most requests, heights and
miniatures), then 2, 5, 6, 4, 7, 8, 9. Requests needing a model go on the model request file, not into a batch.
