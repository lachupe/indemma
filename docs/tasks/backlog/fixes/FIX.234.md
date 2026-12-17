---
id: "FIX.234"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.234"
owner: "unassigned"
stage: "user"
stage_note: "verified by shots 2026-11-22: Code on main: ItemTooltip.for_item() (item_tooltip.gd:43) is the one item card, used at all 10 hover sites."
verified_before: "2026-12-02"
---

# FIX.234 — Details dialog: equipment hover card shows no stats; one item card everywhere
## Goal and scope

The user, 2026-10-17, testing FEAT.58 in main: "equipment tooltip is not the same as in inventory, shows no stats.
This tooltip should be standard anywhere where you hover over the items in game."

Observed: hovering an equipment row in the details dialog (src/runtime/hud/examine_popup.gd) shows a card without the stats
the inventory's item card (ItemTooltip / ItemStats) shows for the same kind of item.

Wanted: one item hover card, the inventory's, wherever an item is hovered in the game (details dialog equipment and
peek lines, inventory, shop, room info item rows, ground items, loot dialog when FEAT.24 builds it), filled from the
same item knowledge (data/items, identify/lore results) by the item's name or keyword.

## Acceptance

- The details dialog's equipment rows show the same card, with stats, as the same item in the inventory.
- Every other place that hovers an item uses that one card (no second item-tooltip path left).

## Validation

examine_popup_smoke (card with stats on an equipment row), inventory_smoke unchanged; quick gate.

## Decisions and evidence

Recorded from the user's FEAT.58 check, 2026-10-17 (feature discussion session).

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree indemma-ui-fixes); gate and SHA in the
coordinator handoff. What changed: `ItemTooltip.for_item()` (src/runtime/hud/item_tooltip.gd) is the one item hover card: it finds the classifier's
kind, the written stats (`ItemStats.find()` by the examined keywords), the examined
entry and the picture as the inventory did, then `build()`s. The inventory window (`tooltip_for()`), the equipment doll
(which showed no stats either; it now gets the inventory's item database) and the details dialog's equipment rows and,
new, its peek lines use it. No second item-tooltip path is left. The shop window's stock (a Tree) and the room info item
rows have no item hover at all today; adding one there is a follow-up, not part of this fix.
Validation: examine_popup_smoke (an equipment row's card shows the warhammer's OB 20), inventory_smoke, equipment_doll_smoke.
Not verified: the look on screen (the user's).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: ItemTooltip.for_item() item_tooltip.gd:43 used at all 10 hover sites; verified by shots 2026-11-22.
