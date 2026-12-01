# Barrier words in the room descriptions (first pass, 2026-10-23)

Sentences with a blocking verb (impassable, blocks, prevents, cannot, too steep/thick, walls off, surrounds, drops off...) in the map's room descriptions, grouped by barrier kind; outdoor and cave terrains only. A first-pass word match: counts are rough; 'wall' includes 'a wall of trees'. Scripts: storage/tmp/barrier-words/mine.py and group.py (beside the checkouts). 29991 rooms; 5385 barrier sentences in 4983 rooms; 4417 outdoor/cave rooms.

Rooms per kind (top terrains), two example sentences each:

```
 1336 Fence, palisade, man-made wall outdoors | {'FIELD': 329, 'CAVERN': 290, 'TUNNEL': 208}
       93 Worn Trail :: A nearly continuous wall of trees and greenery blocks your way north and east.
       99 Worn Trail :: A thick wall of huge trees and entwined greenery prevents you from entering the woods here.
 1003 Dense trees, trunks, forest wall | {'FOREST': 641, 'FIELD': 170, 'HILLS': 52}
       92 Worn Trail :: On both sides, huge trees and tangled weeds flank the path, and prevent you from leaving it.
       93 Worn Trail :: A nearly continuous wall of trees and greenery blocks your way north and east.
  885 Boulders, rocks, rubble, scree | {'FIELD': 220, 'TUNNEL': 142, 'CAVERN': 140}
       146 Before the North Gate of Forlond :: The great, white stone walls that surround the city break only here, and in that gap stands a huge, iron gate.
       200 Worn Trail :: Giant boulders tower over you blocking your passage to the south.
  615 Steep slope, bank, ridge, hills | {'FIELD': 171, 'HILLS': 171, 'FOREST': 73}
       222 Worn Trail :: Big trees seem to surround the path here, and you can see a few of them standing close to the river bank, with their heavy branches leaning out in the
       248 Worn Trail :: To the west lies the coastline of the Gulf of Lhun, but from here it is not possible to reach those sparkling waters, for the banks stand too steep to
  546 Undergrowth, thicket, bushes, brush | {'FIELD': 187, 'FOREST': 153, 'BRUSH': 111}
       231 Bend in the Worn Trail :: Bushes and trees stand at intervals between it and you, but do not block out the view of the gently flowing water.
       244 Worn Trail :: To the east, you can see beyond some valleys, but unfortunately the passage there is blocked off by overgrown bushes.
  447 River, stream, current, deep water | {'WATER': 151, 'FIELD': 103, 'FOREST': 32}
       222 Worn Trail :: Big trees seem to surround the path here, and you can see a few of them standing close to the river bank, with their heavy branches leaning out in the
       229 Bend in the Worn Trail :: The muffled sounds of the river seem to come from the north and west, but you are totally unable to pass through the wilderness to reach it from here.
  274 Drop, ledge, chasm, ravine, gorge | {'FIELD': 79, 'HILLS': 71, 'FOREST': 26}
       587 Path across a Tor :: The grinning streak of a ravine lies some way to the north, while south the hill drops sharply down to lower slopes.
       814 Rocky Plains :: To the north, a large gorge is blocking your way, making travel there impossible, while to the east you are happy to see an old house.
  251 Cliff, precipice, sheer rock | {'FIELD': 73, 'HILLS': 55, 'FOREST': 36}
       232 Worn Trail :: The river lies to the west, but to the east a sandstone rock cliff prevents movement in that direction, although it gets lower to the south where it e
       262 The Nan Duin :: To the north, a cliff prevents you from leaving the water, while to the south you see a high tower.
  210 Roots, vines, creepers, ivy | {'FOREST': 79, 'FIELD': 43, 'CAVERN': 20}
       560 Shadowed Vale :: Steep hillsides covered by moss and vines leads you in a north-south direction, and the convex shapes of hills to your north block all view of what mi
       587 Path across a Tor :: The grinning streak of a ravine lies some way to the north, while south the hill drops sharply down to lower slopes.
  209 Thorns, brambles, briars | {'FIELD': 74, 'FOREST': 60, 'BRUSH': 53}
       416 Vineyard :: North of you a strange bush blocks your path, it grows dense and has sharp thorns.
       420 Outskirts of an Ancient Forest :: You can't go east because fallen trees and wildly sprawling, thorny bushes block your way.
  187 Mountains, peaks | {'MOUNTAINS': 77, 'FIELD': 53, 'HILLS': 26}
       534 Edge of a Forest :: To the west there is a field filled with very high grass; to the south, a barely visible path climbs the mountain side, bending and twisting to take a
       544 Blue Mountains :: The snow-capped peaks of the Blue Mountains surround you on all sides, except to the north, where a small, nearly invisible path leads towards a large
  151 Mist, fog, darkness | {'FOREST': 31, 'FIELD': 25, 'CAVERN': 23}
       731 Small Antechamber :: The bare white walls of the small antechamber stand straight and tall, barring any passage except due east, where a small dark corridor can be seen, l
       2064 A Dark Grove :: Darkness surrounds you and the trees make every move hard.
  115 Marsh, bog, mud, reeds | {'SHALLOW': 31, 'FIELD': 26, 'WATER': 17}
       635 In the Mire :: A serpentine strip of muddy water rimmed by brown weeds crosses the mire, but it does not look deeper than would prevent you from crossing it to enter
       2095 Deep Dry Well :: The walls of this well are made of dry mud.
   89 Fallen trees, logs, deadwood | {'FOREST': 31, 'FIELD': 19, 'CAVERN': 11}
       420 Outskirts of an Ancient Forest :: You can't go east because fallen trees and wildly sprawling, thorny bushes block your way.
       677 Entangled Forest :: The way east is blocked by impassable mounds of dead vegetation and fallen trees.
   83 Hedge, hedgerow | {'FIELD': 44, 'FOREST': 17, 'ROAD': 15}
       706 A Backyard Garden :: A thick green hedge, presumably to keep the local herbivores out, surrounds the garden and prohibits travel anywhere but back the way you came.
       708 A Small Pond :: A high hedge to the east prevents you from going in that direction.
   41 Ruins | {'FIELD': 17, 'HILLS': 5, 'ROAD': 5}
       1232 At a Ruined Hut :: The ruined remains of a small hut are the only thing that breaks the monotony of large boulders and stone blocks.
       3943 Ruined King's Road :: To the east, it leads to the safety of the civilised parts of Fornost, and to the south, it slowly climbs around the hill from which the old castle lo
   36 Webs | {'FOREST': 18, 'TUNNEL': 13, 'CAVERN': 4}
       561 Birchwood :: West of here a tangled web of shrubs blocks the way.
       20992 Hollow of Whispering Shadows :: Their branches have developed into tangled webs that hinder or block passage in every direction.
   35 Ice, snow | {'MOUNTAINS': 15, 'CAVERN': 8, 'FIELD': 3}
       544 Blue Mountains :: The snow-capped peaks of the Blue Mountains surround you on all sides, except to the north, where a small, nearly invisible path leads towards a large
       1497 Path between the Hills :: The rain and snow have rusted most of it but you still cannot see what lies beyond it, but looking up westwards, you see huge walls like those of a ca
```

Coverage today (from STUDY.md, ROCKS.md, BANKS.md): growth (trees, undergrowth, thorns, roots, deadwood; ~2000 rooms) badly, track A; rocks/boulders and water edges (~1300) badly; slopes/banks drawn as grey cliff (track B); marsh/reeds and roots/vines not drawn at all; mountains good. Next: parse per side (direction named in the sentence -> that side's barrier kind) into a table the drawing reads, after track A reports.

## Per side (package 16, 2026-10-24, branch feat91/16-barrier-words)

The rule lives in `tools/barrier_words.py` (`barrier_sides()`, one path); it writes the table
`data/sides/barrier_words.json` (room key -> side -> kind, the sentence as evidence, `words`, `height` low/high, `dense`),
checked by `tests/test_barrier_words.py` (the sentences above and MAPEDIT.9's 15161). Nothing draws from the table yet:
the drawn side kinds stay `data/overlays/readings_sides.json`'s; packages 11 and 17 and the bake read it when they come
(move it under data/world/ then, so the gate's bake rule sees it). Kinds: cliff, chasm, rock_slope, bank, rock, mountain,
ice, marsh, water, hedge, thorns, growth, fence, ruin, wall, mist (rock_slope = a slope or bank whose clause names rock).

Census on adra-2026-09-20 (`python3 tools/barrier_words.py --dry-run` prints it):
- 3393 rooms with a barrier sentence (3596 sentences), 1889 sentences read; 1448 rooms, 1924 sides in the table.
- Sides by kind: growth 649, bank 265, cliff 193, rock 172, thorns 135, mountain 112, wall 88, chasm 71, hedge 59,
  fence 49, rock_slope 48, marsh 34, water 29, ruin 10, mist 8, ice 2.
- Not used: 1470 clauses name no side ("prevents you from entering the woods here", "cannot penetrate its stone walls",
  a pronoun of the sentence before: "In the west they became impenetrable" is counted under no barrier word), 210 no
  barrier word ("a tall dark pile", "a door blocks", "high stalks"), 31 a diagonal only ("to the south-east"), 600 sides
  with a way through them (the words describe the land beyond).
- Against the drawn layer: 1054 sides the same coarse kind, 680 + 61 sides the layer leaves to the terrain default,
  about 128 conflicts: rock drawn where the words say an earth bank 59 (BANKS.md's grey walls), hedge drawn for a
  wall 12 ("an impassable wall" of trees, words wrong), rock drawn for a wall 7, stone drawn for rock 5 (8555 "big rocky
  walls"), stone drawn for a wooden fence 5 (10996, 110935, 113419), water as a kind where the barrier is the bank 10.
- If the words decided the coarse kind, 796 sides would change: 314 terrain default -> hedge, 314 -> rock, 52 -> stone,
  65 rock -> hedge (banks), 15 hedge -> rock, 12 hedge -> stone, 11 stone -> rock, 7 rock -> stone, 6 stone -> hedge.
  Drawing that is package 11/17's call; it needs no bake (the layer is client data), only the rock-on-flat-land rule of
  readings_sides.py would still decide whether a rock side stands.

## Candidates, evidence and a seeded pick (package 17, round 2, 2026-10-25, branch feat91/17-picks)

Round 1 (on main, 5a77a9f40) gave each closed side the first of words, reading, words across, else one default by the
terrain pair. The user, 2026-10-25: "It needs more variation ... more logic and dependency on terrain around ... general
rule probably needs to first list all possible options, then provide ways to eliminate or select possibilities." Round 2
replaces the default step: `tools/side_kinds.py` (one path) writes `data/sides/side_kinds.json`, each closed side of an
outdoor room -> `kind`, `reason` (the chain of evidence that applied), `candidates` (what was left, with weights) and
`run` (the length of its run). Nothing draws from it yet (package 11 will). Tests: `tests/test_side_kinds.py`.

**The unit is the edge** between two cells at one level: both rooms' copies of a side get the same kind (one barrier
per edge), a miniature's rooms in one cell pool their words.

**1. Candidates** (`CANDIDATES`, first match on the pair of terrain classes, symmetric; nobody across = the room's own
class, open land beside water). Two kinds join package 16's: `reeds` (a reed bed at the water's edge) and `shore` (a
gravel or stone shore with a low lip). An "open grass edge" is not a candidate: a closed side must read as no way.

| pair | candidates (base weight) |
|---|---|
| mountain + water | cliff 3, rock 2, mountain 1 |
| mountain + any | mountain 4, cliff 1, rock 1 |
| cave/tunnel + any | rock |
| town/building + water/shallow | wall 3 (a quay), shore 1 |
| water + water | rock 2, shore 1 |
| shallow + water/shallow | reeds 3, marsh 2 |
| shallow + any | marsh 3, reeds 2, bank 1 |
| water + land | bank 4 (the steep earth cliff), reeds 2, shore 1, rock 1, cliff 1 |
| hills + any | bank 4 (the hill scarp), rock 2, rock_slope 1, cliff 1 |
| town/building + any | wall 3, fence 1 |
| forest + any | growth 4, thorns 1, bank 1 |
| brush + any | thorns 3, growth 2, hedge 1 |
| field/road + field/road | hedge 4, fence 2, wall 1 (a dry stone wall), bank 1 (a low bank) |

**2. Evidence**, strongest first, each a small function (`ev_*`); a deciding one ends the chain, the others weight
(x3 up, x0.3 down, x0 out; an evidence that would leave nothing is not applied):

| evidence | reads | effect |
|---|---|---|
| hand | `data/overlays/sides_hand.json`, the user's lines (below) | decides |
| words | a room's barrier words for its side on the edge (package 16), either room | decides |
| reading | readings_sides.json's finer side kind | decides |
| water | the water's kind: RAPIDS terrain, the sea (`sea_mask.bin`), else its reach in `water.json` (river, lake, shallow) | sea: shore up, rock/cliff x2, no reeds; lake: shore up, reeds x2; river: bank x2; shallow: reeds up; rapids: rock up, no reeds |
| drop | the height across the edge: `height.bin` cell means, a water room's reach level | >= 6: cliff x5, no reeds/marsh/hedge/fence/shore; 2.4-6: bank x2, no reeds; < 1: no cliff/rock_slope, reeds and shore x1.5 |
| settled | civil rooms within 2 cells (CITY/INDOORS, or village, farm, inn, corn, orchard, garden, pasture, mill... words) >= 2, dry edges | fence x2, wall x2, bank x0.5, thorns down, growth x0.5 (the hedge stays) |
| wild | wild words (wild, desolate, deep forest, primeval...) within 2 cells >= 3, nobody civil | no hedge, fence or wall |
| marsh near | SHALLOW, water.json marsh share >= 0.3, marsh/bog/reed words within 2 cells >= 2 | reeds up, marsh x2 |
| high country | half the rooms within 2 cells HILLS/MOUNTAINS (not on a mountain side) | cliff, rock x2, rock_slope x1.5 |

**3. The pick.** Edges that continue one border (sharing a grid corner: in line, or turning where no third edge meets;
a T or X junction continues only straight on) with the same context (the terrain pair and the water's kind, or the
same decided kind) form a run. A run draws ONE kind from its pooled candidates (each edge's weights as shares), seeded
by its first room key and side (`side_kind:<key>:<side>`, the stored keys, no position: FEAT.106's way); edges that rule
that kind out (a flat stretch of a cliff run) form runs of their own and draw again. So a kind changes at a junction,
a terrain change or new evidence, never side by side by chance. The area evidence (settled, wild, marsh, high) and the
drop weight inside a run; they do not cut it.

**Hand lines** (the user, 2026-10-25: "I will sometimes give my opinion on what this or the other line (a set of
neighbouring sides) should be ... And this should then be prefered"): `data/overlays/sides_hand.json`, `lines: {name:
{kind, sides: ["<map room id> <side>", ...], origin: hand, evidence}}`, written by `tools/side_kinds.py --add-line`
(the manual's [map edits](../../manual/map-edits.md)); the strongest evidence, and a line's sides are one run whatever
lies between. Ships empty; the fixture is `tests/fixtures/sides_hand_example.json`.

Census on adra-2026-09-20 (`python3 tools/side_kinds.py --dry-run`): 22,316 closed outdoor sides in 13,530 rooms on
16,371 edges. By kind: bank 4013, growth 3704, wall 2656, rock 2149, fence 1923, cliff 1918, hedge 1718, mountain 1690,
thorns 1074, reeds 600, rock_slope 277, marsh 220, shore 133, chasm 117, water 100, rest under 20.

| pair (edges) | kinds |
|---|---|
| field/field | hedge 1275, fence 1069, bank 812, wall 625, growth 108 (words) |
| forest/forest | growth 1807, thorns 384, bank 357, cliff 53 |
| hills/hills | bank 567, rock 505, cliff 209, rock_slope 81 |
| town/town | wall 973, fence 323 |
| mountain/mountain | mountain 837, cliff 297, rock 163 |
| field/water | bank 495, reeds 208, cliff 105, rock 77, shore 55, water 40 (words) |
| hills/field | bank 229, rock 177, cliff 141, rock_slope 56 |
| forest/field | growth 229, bank 38, thorns 33 |
| brush/brush | thorns 124, growth 121, hedge 36 |

Evidence applied (edges): settled 5356, drop 4238, words 1642, water 1439, high 988, reading 820, marsh 470, wild 363.
Decided (the last evidence that changed the leading candidate): table 10641, settled 2218, words 1642, reading 820, drop
361, wild 298, marsh 217, high 163, water 11; the seed took a kind other than the leading one on 5506 edges (the variety).
Runs: 12,672 neighbouring edge pairs on one border, 8,491 the same kind; of the 4,181 that differ, 4,005 at a change of
context (2,805 a terrain pair, about 2,090 words or a reading on one side, 19 the water's kind) and 176 inside one
context where the drop rules the run's kind out. 7,946 runs, 4,519 edges alone (no neighbour on their border, or a
context of their own), 8,648 edges in runs of 3 or more, longest 33. 12,791 sides would change drawn kind (rock -> bank
1681, hedge -> bank 1485, hedge -> fence 1370, hedge -> wall 1072, growth -> bank 657, hedge -> growth 601, growth ->
thorns 512, rock -> cliff 511, mountain -> cliff 498, rock -> reeds 475, ...).

Three areas for the user's eye (`--area ROOM` prints the picks round a room, radius 1):
- A stream through fields, round Lush Fields (118806): the stream's sides bank along both sides (one run each), reeds at
  118826 east; 118806 west and 118821 east growth by the words.
- A village edge, round Lush Grassland near a Mill (117326): fence on 117311, 117312, 117326, 117327, 117328 sides,
  low bank on 117325/117326/117328/117335/117336 south and north (one run drawn bank at 5 percent).
- A lake shore, Pristine Lake (8591/8592): cliff where the land stands 7.8-15.6 over the water, bank at 4.1, the
  reading's cliff at 8591 north; the valley beside it growth/thorns/bank, mountain cliff and rock.
