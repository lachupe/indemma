---
id: "FIX.484"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
---

# FIX.484 — Instance culture mannish picks a town house for mud huts (12864) and the Dunlending encampment package (12856, 12855, 12836)

## Goal and scope

12864 Near an Encampment (south of the Sirannon), the user, frustrated. Words: primitive huts of branches and dry mud east, behind a large irregular wooden fence, small corral with a rickety gate; an unusual rough dew-covered stone building west. Drawn: a big half-timbered mannish town house + grey slab door.

Readings: space:a-decaying-hut (hut of branches packed with mud, culture "mannish", shown world_small): the culture "mannish" likely picks the town-house model. space:inside-a-small-stone-dwelling (shown portal): grey slab fallback. Fix: a hut-of-mud look for the east instance (Dunlending encampment huts drawn in the east room), a rough stone dwelling for the west; no slab.

One package with the Dunlending encampment mapedits (space:a-small-encampment, Dunland), all 16:09-16:10: MAPEDIT.572 (55e21a42, 12856 A Small Corral: make it an instance and move it and the rooms south of it 1 cell south), MAPEDIT.573 (34c0f3f6, 12855 A Small Encampment: no paved road, no stone walls, a Dunlending place), MAPEDIT.574 (152a2eed, 12836 Deep in the Mist: an entrance to the south is missing, at least a small cave).

## Acceptance

- 12864 east: mud/branch huts (no town house); west: rough stone dwelling; no slab door.
- Class count: instances whose reading says hut/mud/branch/primitive but drawn with a town-house model: before -> 0.
- The three mapedits done in the same package.

## Validation

Census of culture-picked models vs reading words, `tools/quick_gate.sh`; one off-screen look at 12864 when captures are requested.

## Decisions and evidence

Related: FIX.483 (slab), FEAT.274 (S1: culture only after name/words/reading parts), FEAT.275, FEAT.276 (S5 icons), MAPEDIT.572, MAPEDIT.573, MAPEDIT.574. Source: HANDOVER-2026-11-13.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: read the hut/dwelling readings, make culture a fallback behind the reading parts, then process the three mapedits as one batch
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main

## Update 2026-11-13 (batch 1113, branch mapedit/batch-1113)

Done by hand in tools/place_by_hand/hand_20261113_dunland_camp.json: A Decaying Hut 13226 (the hut of branches packed with dried mud beside 12864's camp) read culture "mannish", which drew the half-timbered town house; its materials now say culture dunlending, so Settlements.dunland_hut() draws the Dunlending hut (a one-room hand fix, no rule change). The camp's street 12855 and coop 12857 got the same culture (MAPEDIT.573). Still open: (1) the rule class (a Dunland hut whose reading names `mannish` or nobody is drawn as a town house; the census "instances whose reading says hut/mud/branch/primitive but drawn with a town-house model" is not run); (2) the west "unusual building of rough stone walls covered with dew" (space:inside-a-small-stone-dwelling, one room mume:5417134, front mume:8914264 south, drawn with a grey slab door) was not touched; (3) the encampment instance's own outside look from 12864 (space:a-small-encampment, icon hut): no Dunlending camp model exists, the question is whether Dunland_Round_House.glb / Tent_Dunland_Hide.glb should stand there. Status left open for these.

## Closed (2026-12-17)

Old-bugs batch 7. Verdict: solved another way; the class census now finds none.
- No "culture mannish picks a town house" path remains: a building way-in's model comes from one chooser
  (tools/found_gd/edges/door_look.gd building_model(), bake/layout_py/map_buildings.py chosen(): a hand's house_model, the
  in-place line, else door_models.hut_model(), the Dunland hut by culture and words); a hut with no model is drawn by
  PortalIcon build_hut()/build_cabin(), never a town-house model.
- Census run 2026-12-17 (found.json and layout_hand.json spaces whose rooms' words say a hut of mud, branches or wattle, or
  "primitive", against data/world/mouth_seats.json entrance pieces and the house census): 22 spaces, 0 mud or branch huts drawn
  with a town-house model. The two "primitive" hits are Dunland log farmhouses (13982 "a primitive farmhouse made of logs" ->
  houses_farmhouse; 116167 Farm Yard -> houses_timbered_house), not huts.
- 13226 A Decaying Hut: culture dunlending by hand (tools/place_by_hand/hand_20261113_dunland_camp.json); its way in from
  12874 has no town-house row.
- West stone dwelling 12853: the user's MAPEDIT.944 (2026-11-19): "drawn as a small hut, not the house mark"
  (layout_hand.json space:inside-a-small-stone-dwelling, icon hut); no slab.
- The camp's huts: space:dunlending-hut (13228, 13229) stands Dunland_Round_House. MAPEDIT.572, 573 and 574 are done.
