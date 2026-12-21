# 0434 — Inside an instance two buildings join only by a hand's one_roof
Status: superseded by 0501
Date: 2026-12-19   Decided by: the user (via the Laptop stabilization session)
Tags: rooms, roofs, instances, layout   Tickets: MAPEDIT.1471, MAPEDIT.1427

## Evidence
The user, 2026-12-19, at the Dunlending village (MAPEDIT.1471: "there is just one house to the west. But there are two rooms and actually two huts"):
> temple is special case - we know it is one building, we added them into one instance ourself

and, asked whether a way between two huts joins them, confirmed that two separate huts or buildings are joined only by an explicit hand statement, never because they touch.

## Context
ADR 0334 made every roofed room standing beside another inside an instance one building, for the east priest's temple. In the
Dunlending village (space:dunlending-hut) it put the Dog Cage 13227 and the Dunlending Hut 13229, two buildings with no way
between them, under one big round hut. The temple's Entrance Hall 5704 and the huts have the same shape on the map (a roofed room
whose only way leads out onto open ground, a roofed room beside it), so no rule tells them apart; only the user's knowledge does.

## Decision
- Inside an instance, roofed rooms standing beside each other are separate buildings, with or without a way between them (a way
  between two huts is a door between buildings). Rooms standing over each other on one rectangle stay one building.
- A hand's `one_roof: true` on an instance's space line (data/overlays/layout_hand.json, through tools/place_by_hand.py) makes
  that instance's roofed rooms standing beside each other one building under one roof. The Last Bridge Fortress has it
  (spec tools/place_by_hand/mapedit1471_one_roof.json), so the temple stays as ADR 0334 drew it.
- The world keeps its rule: rooms joined by ways are one building; houses in a row are separate buildings with a party wall.

## Why
The user's words: the temple is one building because the user made it one; two separate huts or buildings are joined only where a
hand says so (the user's standing rule: explicit exceptions over broad rules).

## Consequences
Revises in part ADR 0334 (its second clause, "roofed rooms side by side are one building ... with or without an exit"). Every other
instance whose indoor rooms touch now draws them as separate buildings, each with its own lid or house model; an instance the user
sees as one building needs a one_roof line. MapBuildings.joined() (tools/found_gd/rooms/map_buildings.gd and
bake/layout_py/map_buildings.py), SpaceNesting.one_roof(), fact building.one_roof; tests/one_building_smoke.gd holds the rule.

## Sources
MAPEDIT.1471, MAPEDIT.1427; ADR 0334.
