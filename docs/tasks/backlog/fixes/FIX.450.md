---
id: "FIX.450"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.450 — City floors and inner boundaries move to the bake; the FIX.440 timber-village stopgap is deleted
## Goal and scope

The game still decides two looks of a built place that the bake should decide (the user, 2026-11-09: the bake decides looks, the game only
state): a CITY room's street floor (MaterialRule.street_floor()) and its inner boundaries' kind (MapPresentation.local_boundary(), drawn by
the `city` drawer). FIX.440 added a stopgap to both for timber cultures (MaterialRule.TIMBER_CULTURES = ["dunlending"],
Settlements.timber_village()). Move both decisions into the bake (the floor and the inner side's course per room, culture first), have the
game read them, and delete the stopgap and the game deciders.

## Acceptance

- A city room's floor and inner boundaries come from the bake's output; the game reads, never picks them.
- TIMBER_CULTURES and timber_village() are deleted; a forbid pattern (architecture smoke) keeps them out.
- Other cultures (hobbit, orcish, silvan, trollish) get their villages' materials from the bake's rule, not a client list.

## Validation

A bake test of the rule on a made-up village per culture; room_materials_smoke's floor checks against the bake's decision; an off-screen
picture of 13228 (Dunland) and one hobbit and one orcish village.

## Decisions and evidence

- 2026-11-11: Fable's verdict on FIX.440 (ACCEPT WITH CONDITION): the client list is a stopgap owed to the bake; no culture is added to it.
  Candidates found by the FIX.440 worker (rooms naming each culture in readings_materials): hobbit 291, orcish 417, silvan 173, trollish 168.
- Related: the look-decisions work (client door-look deciders to the bake), FIX.443.

## Handoff / resume

Updated: 2026-11-11
Commit: none
Implemented: nothing
Validation: none
Next action: decide which bake pass owns a city room's floor and inner course (with New Worker), then plan the move
Blockers / unverified: none

## Closed 2026-12-11 (Track C triage)

Verified: no TIMBER_CULTURES or timber_village in src/ (the FIX.440 client stopgap is gone); the one remaining list (look.TIMBER_CULTURES, boundary.timber_village) lives in bake/room_rules, so the bake owns the pick and the game only reads the baked street_floor.
