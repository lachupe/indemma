# Banks vs cliffs (FEAT.91, study 2026-10-23)

The user: tall mountain-looking walls appear where the description says "sloppy riverbank"; wanted: something land-mass like (an earth/soft-rock bluff with strata, a grass lip, plants on ledges, a scree apron). Read-only study; counts are from the baked data and the map, marked (est.) where rough.

## 1. What makes tall steep walls outside mountain rooms

| # | Mechanism | Where | Trigger | Height / steepness | Look |
|---|---|---|---|---|---|
| 1 | Word cliffs | tools/word_cliffs.py (KINDS l.41, HEIGHT_LEAST 6) | side fact of kind cliff, wall, rock wall, precipice, escarpment, scarp, 6+ units, from hand or readings | the fact's height, vertical cut face; 781 sides, 273 cut | cut face, rock |
| 2 | Massifs | tools/massifs.py (steps.json, 452 up/down pairs, 152 of them 4-6 and 246 over 6) | "sheer" plateaus, up/down rooms that touch | 2-10+ units, cut | cut face, rock |
| 3 | Floor-order cuts (letter C) | planes stage via heights.json side letters: C 5361, T 1054 sides of 21k rooms | any neighbour floors that differ by about 1.5+ units (CUT_LEAST); from elevation words ("slopes", "rises"), Pandora, the layout; NOT from hard words | up to 20 units, vertical | cut face, rock |
| 4 | Land-feature walls | tools/land_features.py (planes_faces.json land_features: 1075 walls: cliff 333, cleft 698, drop 44) | description words (cleft, drop, ledge...) | few to 10+ units | wall, rock |
| 5 | Mountain falls and rock masses | bake/mountain.py FALL_* l.81-84 (9-20 units, always on beside mountain rooms), ROCK_FALL/MASS l.63-69 | mountain-country rooms, word rocks | 9-20 units, near vertical | rock (correct place) |
| 6 | Side relief | bake/surface_borders.py l.28 | border kinds | 0.8-2.4 units (ridge/bank) | gentle, fine |
| 7 | Shader | src/runtime/world/shaders/world_terrain.gdshader: `steep = 1 - normal.y` (l.941), `rocky = smoothstep(0.3,0.55,steep)` (l.1008) = rock from about 45 degrees to full at about 63; `rock_face()` l.709: drop 8-12 per texel; far rock l.669-685; faces get face_rock (l.729, grey, strata) | slope alone, no country, no word | any | grey rock, always |

Answer to the shader question: yes, slope alone. Any surface steeper than about 45 degrees is painted `mountain_rock` (grey, rock_color 0.38 / high_rock_color 0.51), whatever the room's terrain or words. So mechanisms 2-4 draw as grey mountain rock wherever the floors differ. Mechanism 3 is the main culprit: it is geometry made from elevation, and the shader then calls it rock.

## 2. Misplacement (est.)

Method: rooms on storey 0 with a C or T side whose neighbour (map coordinates) differs in floor by over 4 units, descriptions read for words. Hard = cliff, sheer, precipice, crag, rock face, wall of rock/stone, gorge, escarpment, rock wall, chasm in either room. Soft = bank, riverbank, slope/sloping, gentle, grassy, hillside, embankment, mound, knoll, dune, rolling, hillock, incline in either room. Script: scratch an.py (not committed).

- 3389 faces over 4 units (2612 rooms; 3052 cut, 337 steep). By words: hard 1428, soft only 1113, no word 848.
- Outside MOUNTAINS terrain: 2576 faces: hard 1106, soft only 880, none 590.
- Over 8 units, outside mountains: 438: hard 217, soft only 92, none 129.
- Strictly: soft word in the room's own description, no hard word, terrain not MOUNTAINS: 574 faces in 491 rooms (est.; "rolling" and "gentle" are weak words, perhaps 40 percent of them are real banks and slopes, the rest descriptive).
- So roughly 880 faces (about a third of the non-mountain tall faces) have only soft words, and 590 have no word at all: both are candidates for a bank look; the 1106 hard ones keep the cliff.

Examples (room id, name, drop, phrase):
- 118776 Grassy Hills, 19.4: "The slopes continue to roll further" (see banks-grassy-hills-118776.jpg: a grey sill running across grass).
- 118763 Grassy Hills, 15.4: "gentle slope", "rolling", "grassy".
- 8517 / 8518 Rolling Hills, 15.0: "rolling", "grassy".
- 14244 Grassy Plateau, 14.6: "gentle".
- 7882 Mossy Path, 13.3: "gentle", "gently".
- 18533 Some Trees on the Barren Flats, 16.7: "a dense mass of trees occupy the slopes rising towards the mountains" (banks-barren-flats-18533.jpg: a sheer grey wall at the foot of a green shelf; sandstone outcroppings are named here, a soft rock).
- 13771 By a Forest Stream, 11.0: "the steep bank" (a bank drawn as a 11-unit wall).
- 261 The Nan Duin, 10.2: "The northern bank of the river is barren" (banks-nan-duin-261.jpg: river bank as a grey wall over the water).
- 16476 The Naragul, 11.6: "jagged banks" of a torrent.
- 14134 Sloping Bluff, 10.7: "Sloping from a southern angle, this rocky bluff" (the one place a bluff is the point).
- 14949 Rocky Hills, 11.6: "a western facing slope".

Captures: img/banks-grassy-hills-118776.jpg, img/banks-nan-duin-261.jpg, img/banks-barren-flats-18533.jpg.

## 3. Options

(a) Rule: grey cliff only where a hard word or mountain country says so. At bake: tag each cut/steep side with a "face kind": rock (hard word, MOUNTAINS/rock terrain, massif, word_cliff) or earth (the rest). Cheap: the readings and word_cliffs already know the words; the tag rides in cuts.bin/rock.bin (rock.bin already marks rock; earth faces would simply not set it). Bake: yes (one stage, no new geometry). Runtime: the shader must read the tag instead of deciding by slope.

(b) Earth-bank look in the shader: a ground class "bank" (per SHADER-DESIGN.md: grounds as data, layers plus table) - red-brown/ochre soil and soft rock, horizontal strata (the face_rock strata trick with warmer colours and higher contrast, bands along height), a grass lip over the crest (rock_face()'s lip already hangs ground over the crest), darker debris/scree apron at the foot (use `up`, 0 at foot, for a gravel blend with a talus slope). CC0 candidates on ambientCG (search names, not downloaded, verify ids): layered sandstone / Rock "Cliffs" sets, "Ground" soil sets (dry cracked earth), "Gravel", "Rock Sandstone". Runtime only (a second face colour and a mask), about 1-2 days; if the tag from (a) exists it is just a branch.

(c) Shape: where the words are soft, the bake caps the cut: no vertical cut, a slope of 35-60 degrees (the strips already slope) and a lower height (say at most 6-8 units, bank 3-5 by a river). Bake change in the C-letter decision (mechanism 3) and in word_cliffs only for non-hard kinds; touches heights, so a full bake and the cliff/gate tests: 2-3 days and risky for walkability and the cut contract (steps.json).

(d) Vegetation on the face and top: bushes, roots, grass tufts from assets/nature scattered by the face mask along the lip and on ledges (cell-free, noise-placed per the no-straight-lines rule). Runtime scatter, 1-2 days, the finishing touch.

## 4. Recommendation and order

1. (a) + (b): tag earth faces at the bake (rule: rock only for hard words, mountain terrain, massifs and word_cliffs; everything else earth) and add the bank ground in the shader. This removes the user's complaint at once and costs the least (the shapes stay, the colour and the strata change). One refreeze, only if the tag lives in a baked file.
2. (d) dressing on the earth faces (lip and ledges) - the photo's look needs it.
3. (c) shape: lower and slope soft-word faces, after the look is judged; the 15-19 unit "Grassy Hills" faces should not exist at all and likely need the layout (elevation words) fixed rather than a cap.
Don't start before the user picks; each needs a ticket.
