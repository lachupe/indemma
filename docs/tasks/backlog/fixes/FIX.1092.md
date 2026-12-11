---
id: "FIX.1092"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1092 — The hatch lid over a catacomb way down lies flat at its middle's land height and stands over the land downhill (10972)
## Goal and scope

catacomb_entrance_smoke: `10972: the lid of the way down on the land (0.19 over it)`: the hatch over the catacomb way down (RoomExits.build_vertical_door(), Hatch_down) is laid by Placement.lay_point() at the land under its middle; on 10972's slope its downhill foot stands 0.19 over the land (foot -1.04, land -1.23). Not FIX.1091's cause: unchanged by that fix.

Fact and owner: not looked up (the hatch's footing; src/runtime/rooms/room_exits.gd build_vertical_door, Placement.lay_point).

## Acceptance

- A way's lid lies on the land under its whole footprint (its lowest edge within LANDED_TOLERANCE), never only at its middle.

## Validation

catacomb_entrance_smoke by name.

## Decisions and evidence

- Seen 2026-12-11 on 470966baa1 and the relshape branch (<storage>/jobs/rs-cata.log). Was green on 2026-12-08 (the c6-main run in storage), so a later land or footing change tilted the ground under it; not traced.

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/release-map-shape
Implemented: nothing.
Validation: red, by name, on fix/release-map-shape.
Next action: find what moved since 2026-12-08 and lay the lid by its footprint (one footing rule).
Blockers / unverified: cause since 12-08 not traced.
