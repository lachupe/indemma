---
id: "FIX.702"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.797"
superseded_by: "FIX.797"
closed: "2026-12-12"
---

# FIX.702 — Houses: 5 house fronts draw no model (release verify 'houses on the land, no_model'): 18265 W, 21446 E, 5284 N, 7816 E, 972 W - three different causes, no seat outside or inside
## Goal and scope

The release verify warns "houses on the land, no_model" for five house fronts (bake/house_faults.py kind `no_model`, from
bake/verify.py verify_house_faults()). The game draws no house model there, so the house a way leads into is nowhere on
the land. In all five a model WAS picked; `lay()` in bake/building_fronts.py found no seat outside (`seat()`, or the cliff
rule) and the inside fallback (`rim_seat()`) failed too, so the row got `no_ground` (building_fronts.py, lay() ~494-504).
Rows: the baked world's `mouth_seats.json` `buildings`; portals: `edges.json.gz`. Owned paths: bake/building_fronts.py
(picker and seat), the house portal classification.

| Front | Room -> house | Picked | Why no seat |
|---|---|---|---|
| 18265 W | Road at the East Bank (ROAD) -> 18816 Fording the Isen (shallow water) | house, rohan, worn; portal entrance_model "cottage" | west cell 18274 is a river room; inside, the road walk. The portal is a hand instance (the fords and camp, arrow census A006, 16 rooms), not a house: treated as one by mistake |
| 21446 E | Southward Bend in the River (WATER) -> 21921 Hythe on the Celebrant (z -1) | house, elven; Hythe_Boathouse_Elven.glb | east cell 21725 Shining Lawn is another room's land; inside is river ("water under the model") |
| 5284 N | Ruined Overlook (HILLS, floor 9.9) -> 75954 Inside a Ruined Tower (hidden door) | tower, mapedit_models_numenorean_tower_ruined_shell | north cell 5168 Old East Road (floor 4.1), the road below the overlook; inside: another's land (walk/door/stand) |
| 7816 E | Worn Foothills (floor 77) -> 7817 An Abandoned Hut (hidden door) | hut; Ruined_Cabin.glb | east cell free but a cliff (14.0 down outside, 12.4 inside) |
| 972 W | In Front of a Small Hut (FIELD, floor 0.25) -> 973 A Small Hut | hut, dwarven; Small_Cabin.glb | west cell free but water at floor height (ground_of() docstring already names "973 at 972 W"); inside, the core is 1.0 from the side |

Not one cause but three: (a) a portal that is not a house (18265; 21446 close: a boathouse whose front room is water);
(b) the outside cell is another room's (5284) or water (972); (c) terrain, a cliff in a free cell (7816).

## Acceptance

- Each kind is handled by a rule, not per room: (a) a portal into a non-house place (ford, water-front boathouse) is not
  given a land house front, or gets its own look (a boathouse on the water edge); (b)/(c) a house with no land seat gets a
  stated fallback (a seat raised/lowered on the slope, the model on the bank beside, or the house drawn on the next free
  side) with the reason recorded on the row.
- Release verify "houses on the land, no_model" reads 0, or lists only rows with a recorded reason the user accepted.

## Validation

`python3 -m bake.house_faults WORLD` on the next bake: no_model 0 (or the named exceptions). Pictures of the five fronts.

## Decisions and evidence

Laptop, 2026-11-29 (L-JOB tickets-1129 from mume-19), read from the pulled world pack (store world of 2026-11-29 10:22) and
the store map. Not verified: which walk/door/stand area blocks 5284 and 18265 inside (lay()'s `held` mask was not re-run).
Room words not yet read for a wanted look at 21921 (Hythe) and 18816 (the ford).

## Handoff / resume

Updated: 2026-11-29 CET
Commit: none (ticket only)
Implemented: nothing
Validation: data read only
Next action: decide (a) first: which portals are houses at all
Blockers / unverified: see above

## Covered by FIX.797 (2026-12-02)

This defect is one case of root-cause ticket FIX.797, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.797's proof must cover: when FIX.797 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.797

The same seven rows as FIX.785, a model-per-place case. Closed 2026-12-11 in the Track C triage: duplicate of FIX.797.
