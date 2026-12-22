---
id: "FIX.269"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.269"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.269 — Under the bridge: a room with water a hand placed in a bridge's cell, whatever its size
## Goal and scope

`LayoutLand.hand_river_under()` (MAPEDIT.89) keyed on "both whole cells, the other room dry". The user, 2026-10-24: "Any
room placed under the bridge, with water in some form - is a room under the bridge". Now: a room with water (water())
that a hand placed in the cell of a bridge room (MapLayout.is_bridge()) is the river under that bridge, whatever its size.
The half-cell squeezes (River Glanduin 13448, A Mountain Lake 8489) stay out because the dry room they sit beside is no bridge.

## Acceptance

- 17694 stays under 5919802; 13448 and 8489 are not placed under anything.
- `tools/found_refresh.sh` proposes nothing (0 entries; found.json byte for byte as it was, bake input unchanged).

## Validation

found_refresh on adra-2026-09-20-9c10a6c6.xml: 0 entries. quick_gate with terrain_smoke, hand_edits_hold_smoke, found_tool_smoke.

## Decisions and evidence

The whole-cell and dry-room conditions are dropped; the bridge room must not be water itself (a deck in its river's own
cell is the other case, is_deck()), nor a deathtrap, nor taken.

## Handoff / resume

Updated: 2026-10-24
Commit: branch fix/hand-small
Next action: none

Reconciled 2026-10-31 (arch agent): landed on main in adc119aa1 (Merge fix/hand-small); status set to done.
