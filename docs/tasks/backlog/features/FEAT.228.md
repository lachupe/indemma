---
id: "FEAT.228"
kind: "feature"
status: "superseded"
priority: "P1"
area: "bake/instances"
renamed_from: []
owner: "unassigned"
superseded_by: "FEAT.229"
closed: "2026-12-21"
---

# FEAT.228 — Footprints, plinths, instance sites and icons (Prancing Pony, Ost-in-Edhil)
## Goal and scope

Instances and important places need a place on the map and a proper representation. Fable's rules:
- Footprint (R6): a built room (hall, room_in_house, inn, tower, shrine, tomb, shop, cellar) whose ground is a laid floor stands on a level plinth at its solved height, and the land meets the plinth at its walls, never a plate's band. Halls and temples stand on a level plinth the land meets (user decision). Fixes the Tharbad temple (12343/12344/12345 floors, MAPEDIT.530, 524, the user's item 15) and is the same pass as the vacated-cell rule (FIX.442) and FEAT.216.
- Site (R7): every space gets a `site` written by the bake into found_land.json: cell, facing, setting (what the mouth is set in), way-in kind (cave mouth, building door, gate, stair head) and symbol. The client only seats the model. Until then stop hand-placing entrances by cell (MAPEDIT.539, 557); they become `site` overrides.
- Complex (R8): Ost-in-Edhil (151 rooms, icon town, depth 1) as one complex with several storeys over one footprint; the world frame shows the building, the frames stack inside (MAPEDIT.537/538/540/541/544).
- Building (R9): the Prancing Pony (inn, 5 rooms, depth 2, icon house) chosen by place.kind, scale and fame, with an interior plan (common room, stair, upper rooms).
- Icons (R10): the icon set gains ruin (391 rooms), temple, inn, waterfall, bridge and gorge (user decision); the landmark registry's kind and tier choose the symbol and promote drafts (FEAT.137); the bake writes the symbol, PortalIcon draws it. A temple is a `house` or a `door` today, an inn a `house`, a keep a `gate`.
- Caves set: FEAT.212 shell opens at the cave_system mouth records; kitless caves stay plain cave (add the guard test).

**Split 2026-11-10 (the user via the coordinator):** the `site` per space (R7), the instance types and the generic
icon per type (R10's "which symbol") are now FEAT.224's instances table (storage-notes/followup/feat224-entrances-plan.md
"R1 design"). The Pony-style special buildings (R9), the Ost-in-Edhil complex (R8), the plinths (R6) and the new icon
kinds (R10) are FEAT.229, the late phase. This record stays as the source of R6-R10's evidence.

## Acceptance

- Acceptance cases: the Prancing Pony in Bree is one enterable special building with an interior plan; Ost-in-Edhil is one complex with stacked storeys; the Tharbad temple floors are level on a plinth; each space has a `site` (a space without one is a red in the census).
- Icons for ruin, temple, inn, waterfall, bridge, gorge exist and the registry chooses them.

## Validation

Contract tests: one height writer per object kind; footprint floor byte-identical; census red for a space with no site; pictures of the three acceptance cases; one release bake.

## Decisions and evidence

User decisions 2026-11-11: halls and temples stand on a level plinth the land meets; add icon kinds ruin, temple, inn, waterfall, bridge, gorge. Sources: storage-notes/reviews/fable-reading-v2-application-2026-11-11.md R6-R10 and section 5 items 7-10, 14; USER-READING-BRIEF; fable-bugs finding 2. Related FEAT.137, FEAT.146, FEAT.212, FEAT.216, MAPEDIT.558, 562.

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: after canyons and land cover; the last phase of the plan
Blockers / unverified: none

## Superseded 2026-12-21 by FEAT.229

Its own split note (2026-11-10) moves its parts to FEAT.224 and FEAT.229. This ticket was P1, FEAT.229 is P2. Audit 2026-12-21, reviewed by Fable.
