---
id: "FIX.273"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "FIX.273"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.273 — The Fornost ruins: miniature models squeezed, sides of brush and fences, the gate in the palisade
## Goal and scope

The user, 2026-10-25, with two screenshots at 116769 Grassy Field near Fornost (203,-5) and 3967 In the Roofless House (205,-7):
"Something is off in the way miniatures draw some models. Is it all fences and brush really? Can you double check the
descriptions? I thought this was already ruins of the old fornost."

Then, at 3933 West of the Wooden Gate (213,-6, ROAD): "This entrance is actually entrance to the old fornost. Place a tower wall
and gates".

Three rules, no hand entries:

- **A. Miniatures and rooms drawn small or stretched** (src/shared/map/rect_index.gd `shape_back()`, src/runtime/rooms/room_borders.gd
  `lay_border()`, src/runtime/world/local_space_root.gd `unstretch_by()`): a room drawn over a rectangle other than a cell or at a
  scale under 1 (a room a hand or Pandora sized, a room of a mild miniature; the Fornost ruins' rooms are 0.09 x 0.18 of a cell
  at scale 0.09 in the world's frame) is drawn stretched east and north and not up (RectIndex.size_basis()). Its props, mobs,
  ways and dressing were turned back to their own shape at the room's scale (unstretch_by()); its border pieces (the hedges,
  fences, walls and rocks along its closed sides, RoomBorders, laid as BarrierBatch MultiMeshes, often after the build) were
  not: squeezed east and north to the room's scale and full height up, tall thin spikes. Now the one turn back
  (`RectIndex.shape_back()`, kept on the view as `MapRoomView.shape_back`) is taken by every border piece as it is laid, and
  by the gate's towers. Changes: every room of open country (FIELD, BRUSH, ROAD, FOREST, HILLS, MOUNTAINS, SHALLOW) with a
  closed side drawn stretched or small: 435 rooms on adra.xml, the most in the Misty Mountains (129, mild miniatures), no area
  (89), Fornost (35), the Old East Road (31), the Old Forest Road (24), the Road to Fornost (21), the Ettenmoors (21), Moria
  (12), the Lorien Surroundings (12), the Northern Anduin Vale (9), the Tower Hills (9), Dunland (8), the Shire (8), and 11 more
  areas with 1-5 each.
- **B. Ruins, city walls and rock faces by the words** (RoomBorders): why it fell to brush and fences: nothing read the words
  of these rooms for their closed sides. found.json and readings_sides.json have no entry for them; the drawn kind is the
  terrain's (FIELD, ROAD: hedge), and its accent was the words' hedge/fence/low-wall words (ACCENT_WORDS, which had none of
  "crumbled walls", "city wall", "ruins") else the field's default, a hedge three times in four, a fence the fourth.
  (tools/barrier_words.py reads only sentences with a blocking verb: "The high city wall turns from the east to the south"
  and "Sheer rock faces ... rise high to the north and east" are no barrier sentence; data/sides/side_kinds.json is a table
  nothing draws, unchanged here.) Now, for open country (border_place()):
  - `in_ruins()`: a room whose words (RUIN_WORDS: ruin*, crumbl*, rubble, remnants, remains of, piles of stones, white or
    moss-clad stones, stone blocks, roofless, fallen walls, destroyed, city/outer wall) or the words of two of the rooms
    beside it say ruins is bordered by low broken masonry (the "wall" accent's mossy wall fragments) and now and then a
    scatter of fallen stones ("cairns"); where its words name a grove or birches taken root in the ruins, trees;
  - `side_words_accent()`: a side the words put a city wall on (CITY_WALL_WORDS with the side in its clause, the sentence
    before's sides where it names none, both sides of a corner the words name) is the new "city_wall" accent, the wall
    fragments stood 3.4-4.2 tall and close; a side the words put a sheer rock face, a cliff or a sheer drop on is the "lip"
    accent (crags);
  - `palisade_side()`: a side the words put a palisade, a stockade or a wooden wall on (in the sentence, else the side a
    town's room stands across on MUME's grid) is the new "palisade" accent (the survival kit's fortified fence, 2.2-2.5 tall).
- **C. The gate in the palisade** (MapPresentation.palisade_gate(), door_look(), boundary(); RoomDoors.build_gate_towers()):
  a door between a town's room (CITY or INDOORS) and the country where either room names a palisade, a stockade or a wooden
  wall is the palisade's door (door look "fence", the palisade's stakes across the side, RoomDoors.build_fence_doorway()); where
  the town's room is named a gate (3902 Gate in the Palisade) it is a gate in plain sight, whatever the map hides of it
  (HIDDEN), flanked by two timber watchtowers (the outpost kit's plain one, `outpost_watchtower_low`, 6.5 tall at full
  scale). Its side is the palisade from either room whatever the rooms beside it in that room's frame say (3933's east lay
  on the hill's rock: the stone door panel and the bare column of the user's screenshot). Timber, not stone: the words of
  both sides name a wooden palisade (3902 "This wall was raised to shield the citizens of new Fornost", 3934 "the wooden
  palisade rises", 3907 "a wooden wall"); the timber towers answer "a tower wall and gates" in the same wood. The palisade
  continues along the ruins' east sides by B (3934, 3935). The town's own side (3902 west) draws the same gate in its own
  frame (the town is a space of its own, scale 1); the two are in different frames, so they do not stand on one another.

## Acceptance

- In a miniature or a room drawn small, hedges, fences, walls and rocks along the sides keep their shape (no tall thin
  spikes); the Fornost ruins read as broken masonry, the city wall tall along its north and west, rock faces where the words
  say, trees where a grove grows; the gate west of the living town stands between two towers in the palisade.
- The user's look (presentation acceptance stays explicit).

## Validation

- tests/fornost_ruins_smoke.gd (new, map tier): the uniform turn back, the ruins words, the city wall and its corner, the rock
  faces, the palisade sides, the gate from either room, its fence boundary, its two towers.
- `GATE_JOBS=2 tools/quick_gate.sh` on the branch (see the hand-off).
- Pictures (off screen, xvfb, Forward+): /home/aza/mume/storage/tmp/fornost-ruins/before/ and after/: 116769, 3967 (play,
  wide, eyes), 3933 (play, eyes); after/ also 3933-close, 3967-close, 3955-close, 116769-close (orbit size 9, the miniature
  near).

## Decisions and evidence

Per room and closed side (the rule's reading; "before" is what the old accent rule drew: the words' hedge/fence/wall word
else the field's hedge or fence by the edge's hash):

| Room | Side | Words' side cue | Before | After |
|---|---|---|---|---|
| 3934 Ruins at the Wooden Wall (FIELD) | east | palisade | hedge/fence | palisade |
| 3934 Ruins at the Wooden Wall (FIELD) | south | rock face | hedge/fence | lip |
| 3935 Ruins at the Wooden Wall (FIELD) | north | ruins | hedge/fence | wall/cairns (ruins) |
| 3935 Ruins at the Wooden Wall (FIELD) | east | palisade | hedge/fence | palisade |
| 3936 Grassy Ruins (FIELD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3938 Overgrown Ruins (FIELD) | north | city wall | hedge/fence | city_wall |
| 3939 Ruins of Fornost (FIELD) | north | city wall | hedge/fence | city_wall |
| 3941 Among the Ruins (FIELD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3942 Ruined King's Road (ROAD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3944 At the Old City Wall (FIELD) | north | city wall | hedge/fence | city_wall |
| 3947 In the Ruined House (FIELD) | north | city wall | hedge/fence | city_wall |
| 3949 Ruined King's Road (ROAD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3950 Gallows Hill (HILLS) | north | - | wall/cairns | wall/cairns |
| 3950 Gallows Hill (HILLS) | east | - | wall/cairns | wall/cairns |
| 3950 Gallows Hill (HILLS) | south | - | wall/cairns | wall/cairns |
| 3951 Old Gallows Street (ROAD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3951 Old Gallows Street (ROAD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3953 At the Old Fountain (FIELD) | north | ruins beside | hedge/fence | wall/cairns (ruins) |
| 3954 Overgrown Ruins (FIELD) | north | ruins | hedge/fence | wall/cairns (ruins) |
| 3954 Overgrown Ruins (FIELD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3955 At the Wall (FIELD) | north | city wall | hedge/fence | city_wall |
| 3957 At the Corner of the City Wall (FIELD) | west | city wall | hedge/fence | city_wall |
| 3957 At the Corner of the City Wall (FIELD) | north | city wall | hedge/fence | city_wall |
| 3957 At the Corner of the City Wall (FIELD) | east | ruins | hedge/fence | wall/cairns (ruins) |
| 3958 At the Breach in the Wall (FIELD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3962 The Small Street (ROAD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3962 The Small Street (ROAD) | east | ruins | hedge/fence | wall/cairns (ruins) |
| 3963 Inside the Old Stables (FIELD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3963 Inside the Old Stables (FIELD) | east | ruins | hedge/fence | wall/cairns (ruins) |
| 3963 Inside the Old Stables (FIELD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3964 Ruined King's Road (ROAD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3964 Ruined King's Road (ROAD) | east | ruins | hedge/fence | wall/cairns (ruins) |
| 3965 Inside the Fallen Walls (FIELD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3965 Inside the Fallen Walls (FIELD) | north | ruins | hedge/fence | wall/cairns (ruins) |
| 3965 Inside the Fallen Walls (FIELD) | east | ruins | hedge/fence | wall/cairns (ruins) |
| 3966 At the Small Backyard (FIELD) | west | ruins beside | hedge/fence | wall/cairns (ruins) |
| 3966 At the Small Backyard (FIELD) | east | ruins beside | hedge/fence | wall/cairns (ruins) |
| 3966 At the Small Backyard (FIELD) | south | ruins beside | hedge/fence | wall/cairns (ruins) |
| 3967 In the Roofless House (FIELD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3967 In the Roofless House (FIELD) | north | ruins | hedge/fence | wall/cairns (ruins) |
| 3969 Ruined King's Road (ROAD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3969 Ruined King's Road (ROAD) | east | ruins | hedge/fence | wall/cairns (ruins) |
| 3970 Bend in the Path (ROAD) | west | ruins | hedge/fence | wall/cairns (ruins) |
| 3971 Ruined King's Road (ROAD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3972 The Old Street (ROAD) | north | rock face | hedge/fence | lip |
| 3972 The Old Street (ROAD) | south | ruins beside | hedge/fence | wall/cairns (ruins) |
| 3973 End of the Old Street (ROAD) | north | rock face | hedge/fence | lip |
| 3973 End of the Old Street (ROAD) | east | rock face | hedge/fence | lip |
| 3975 Ruined Barracks (FIELD) | north | ruins | hedge/fence | wall/cairns (ruins) |
| 3975 Ruined Barracks (FIELD) | east | ruins | hedge/fence | wall/cairns (ruins) |
| 3975 Ruined Barracks (FIELD) | south | ruins | hedge/fence | wall/cairns (ruins) |
| 3977 Winding Path up the Hill (HILLS) | west | - | wall/cairns | wall/cairns |
| 3977 Winding Path up the Hill (HILLS) | south | - | wall/cairns | wall/cairns |
| 3978 Entrance to the Burial Grounds (FIELD) | north | - | hedge/fence | hedge/fence |
| 3978 Entrance to the Burial Grounds (FIELD) | east | - | hedge/fence | hedge/fence |
| 3979 The Burial Mound (FIELD) | west | - | hedge/fence | hedge/fence |
| 3979 The Burial Mound (FIELD) | north | - | hedge/fence | hedge/fence |
| 3979 The Burial Mound (FIELD) | south | - | hedge/fence | hedge/fence |
| 3980 Top of the Burial Mound (FIELD) | west | - | hedge/fence | hedge/fence |
| 3980 Top of the Burial Mound (FIELD) | north | - | hedge/fence | hedge/fence |
| 3980 Top of the Burial Mound (FIELD) | east | - | hedge/fence | hedge/fence |
| 3980 Top of the Burial Mound (FIELD) | south | - | hedge/fence | hedge/fence |
| 3983 Forest outside the Breach in the Wall (FOREST) | north | - | trees | trees |
| 3983 Forest outside the Breach in the Wall (FOREST) | south | - | trees | trees |
| 116756 Field under Grey Peaks (FIELD) | west | rock face | hedge/fence | lip |
| 116756 Field under Grey Peaks (FIELD) | south | rock face | hedge/fence | lip |
| 116769 Grassy Field near Fornost (FIELD) | north | rock face | hedge/fence | lip |
| 116769 Grassy Field near Fornost (FIELD) | east | rock face | hedge/fence | lip |
| 3933 West of the Wooden Gate (ROAD) | east (door to 3902) | 3902 "Gate in the Palisade" | a stone door panel on the hill's rock side | the palisade gate between two timber towers |

Not changed: 3978-3980 (the burial grounds: an iron gate, oaks, no ruin words), 3983 (FOREST: its trees), the INDOORS houses
(3945, 3946, 3956, 3974, 3981, 3982: walls of their own), the ROAD rooms with no closed side.

## Handoff / resume

Updated: 2026-10-25
Commit: see branch `fix/fornost-ruins`
Implemented: A, B, C as rules (above).
Validation: tests/fornost_ruins_smoke.gd 13 checks; quick gate on the branch.
Next action: the user's look.
Blockers / unverified: the Compatibility renderer; at the miniature's scale (0.09) the ruins' masonry is small, as its props
are; side_kinds.json (FEAT.91 package 17's table) does not read these words yet (its own rule).
Undo: revert the branch's commit (RoomBorders' ruins/city wall/palisade rules and accents, RectIndex.shape_back(),
lay_border()'s turn back, MapPresentation.palisade_gate() and its two uses, RoomDoors.build_gate_towers()).
Proposed TODO / changelog text: FIX.273 the Fornost ruins: border pieces keep their shape in miniatures; ruins, city walls,
rock faces and palisades by the words; the palisade gate between two towers.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
