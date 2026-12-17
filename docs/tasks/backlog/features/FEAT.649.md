---
id: "FEAT.649"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.649 — Marble, granite and basalt pictures on built floors, walls and props
## Goal and scope

Request: the user, 2026-12-16, while FEAT.453 step 3 added granite, marble and basalt to the cave shell: "It looks like we could use
the marble and similar polished materials for the other surfaces, not just caves, right?"
Outcome: the built surfaces that already name these stones draw them with the cave shell's pictures instead of a tint or a plain stone:
marble floors (bake/rooms/room_floors.py `marble`, drawn today as road_surfaces.py `white_stone`), marble stone walls
(bake/ways/kinds.py STONE_WALLS `marble`, a tint in bake/room_rules/room_facts/look.py KIND_TINTS), marble props and bridges
(src/runtime/rooms/prop_looks.gd, src/runtime/bodies/object_bridges.gd), and granite or basalt where a built room's words name them.
Polished stone reads polished (low roughness), not the cave's rough grain. Excluded: the cave shell (FEAT.453) and new downloads.
Depends on: FEAT.453 step 3 (feat/453-granite-marble-basalt brings Marble012, Granite005A over Rock028, Rock035 into the mountain pack).
Constraints: ADR 0212 one owner per fact; reuse the store's pictures, no copy per surface.

Fact and owner: to find with `tools/facts.py who` for room floor material and wall kind before design.

## Acceptance

- A marble floor, wall or prop in a built room (Moria's halls, Fornost, Eregion) shows marble's veins and a polished sheen up close.
- Granite and basalt named by a built room's words draw their grain; rooms naming no stone look as today.

## Validation

Off-screen pictures of a Moria marble hall and a Fornost room before and after; the room floor and wall tests that cover the materials.

## Decisions and evidence

Filed 2026-12-16 by the Unfinished topics session from the user's question; priority for the user to set.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.453 step 3 lands, refine (indemma-refine) and find the floor, wall and prop owners
Blockers / unverified: FEAT.453 step 3 landing
