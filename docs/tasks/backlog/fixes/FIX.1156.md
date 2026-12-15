---
id: "FIX.1156"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1156 — Mine cart extends beyond its reserved placement width

## Goal and scope

The mine cart introduced by FEAT.612 (grounded props) can extend sideways outside the space reserved for it.
The model and its orientation must fit the footprint used to keep carts clear of walls and paths.

The cart dimensions come from `data/props/rules.json` under `kinds.mine_cart`.
`src/runtime/rooms/prop_slots.gd` computes the occupied circles in `footprints`.
The facts registry has no separate row for this prop's dimensions.

## Acceptance

- The drawn cart fits the width and length of its reservation and stands on the floor.
- Its occupied circles clear stairs, room edges and walking space.
- Keep the existing footprint tolerances. Inspect a whole furnished room with the corrected cart.

## Validation

Run `tests/run_all.sh --no-cache props_smoke` and `tools/quick_gate.sh --add-test=props_smoke`.

## Decisions and evidence

Main at `2133fd5f96` reports the same failure as the test cleanup. Synthetic room 75 draws
`vis612_mine_cart_ore` at 1.650035 wide, 1.276442 tall and 0.975211 deep. The radius is 0.6
and the reserved length runs along Z. Even with the 0.05 tolerance the permitted width is 1.25.
The obsolete minimum model length is independent of this failure.

## Handoff / resume

Reproduced headlessly on 2026-12-15 in the tests review. The visuals owner should check the model's
local axes and placement at full scale. No asset, placement rule or user-visible behaviour changed here.
