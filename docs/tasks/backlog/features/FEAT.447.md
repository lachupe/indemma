---
id: "FEAT.447"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.447 — A bridge room whose two ways meet at a corner drawn as one diagonal deck from one way to the other (MAPEDIT.663)
## Goal and scope

The user, 2026-11-13, at A Rickety Rope Bridge 3474 (MAPEDIT.663): "place the brige visually diagonally, north to east."

3474's only ways are north (A Path to an Old Rope Bridge 3475, squeezed into the north half of the same cell by
MAPEDIT.665) and east (Rickety Old Bridge 3473). A bridge room whose two ways meet at a corner is drawn today as an L
(FEAT.124, `PropSlots.turn_slot()`, `ObjectBridges.build_turn()`): two straight arms round the corner. The user asks for
one straight deck running diagonally from the north way to the east way. No hand layer can say it.

Scope: an option (a rule for rope and plank bridges, or a hand field on the room) that draws a corner bridge as one
diagonal deck from the middle of one way's side to the other's, its people standing on it; `src/runtime/bodies/object_bridges.gd`,
`src/runtime/rooms/prop_slots.gd`.

## Acceptance

- 3474's rope bridge runs as one deck from its north way to its east way, diagonally across its half cell, ends on 3475
  and 3473.
- Everyone in the room stands on the deck (FEAT.124's rule).

## Validation

A smoke for a diagonal corner deck (ends on both ways, standing places on it); quick_gate; a picture of 3474.

## Decisions and evidence

Asked the user: every corner bridge diagonal, or only where a hand line says so (the L stays elsewhere)?

## Answer

The user, 2026-12-01 ~08:10 (to the coordinator): "depends, some must be causeways like in that place on ancient broken
road. Some look better as L. Keep L for now, default."

Decided: the L (FEAT.124) stays the default for every corner bridge. A hand line may ask, per bridge, for a causeway or
a diagonal deck (e.g. the ancient broken road); no rule makes corner bridges diagonal. Priority P3.

## Handoff / resume

Updated: 2026-12-01
Commit: none
Implemented: nothing yet
Validation: none
Next action: when picked up, a per-bridge hand field (causeway / diagonal deck), the L staying the default
Blockers / unverified: none
