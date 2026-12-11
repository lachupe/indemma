---
id: "FIX.1093"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1093 — A cave mouth the bake calls water_rock for water before a land room's side floats at the room's floor with no foot (space:a-deep-valley, 8466 north)
## Goal and scope

placement_contract_smoke (map tier), red on fc4dbcdaed and 470966baa1: `space:a-deep-valley icon INTO_FACE: -0.81 over the lowest ground -8.07 and no foot down to it (foot inf)`. The space is a hand-made instance since 105785e430 (2026-12-09, MAPEDIT.1353/1377), entered north from Perilous Path 8466.

Fact and owner: wayin.drawn (the bake's mouth word, bake/planes/mouth_choice.py:mouth_word, record data/world/mouth_seats.json `drawn`); the knob's footing src/runtime/world/model_footing.gd:knob_on_land.

## Acceptance

- A cave mouth stands on the land or the water before its side, never in the air, and no model floats over a foot's worth of air with no foot (placement_contract_smoke at 0 off).

## Validation

placement_contract_smoke by name (about 8 min).

## Decisions and evidence

- Probe (scratch tests/zz_probe_relshape.gd, <storage>/jobs/rs-probe.log): the icon's seat() footing is SINK (drop 7.47), then knob_on_land() places it again INTO_FACE with level -0.81 and foot 7.26, and adds no foot because the icon carries CaveMouth.WATER.
- The bake chose `water_rock` for 8466:north (mouth_seats.json unlaid `water before the side`): water lies in the valley before the side, 8 below the path. BankMouth.build() marks a water_rock WATER, and knob_on_land()'s water branch stands it at the room's floor, "which is its water's surface": true for a room of water, not for a land room with water before its side. The rock hangs at the path's floor over the valley.
- Which owner fixes it is open: the bake gives the water's level for a water_rock before a land room's side (its seat), or the client reads the water before the side (GroundHeight.water_near()) instead of the room's floor. The bake owns the land and the choice, so its seat is the likelier owner (needs a bake).

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: branch fix/release-map-shape
Implemented: nothing (diagnosis only).
Validation: red by name on 470966baa1.
Next action: decide the owner of a water_rock's level before a land room's side; fix there.
Blockers / unverified: not fixed; the Bug Fixes session's relshape worker ran out of brief (state note).
