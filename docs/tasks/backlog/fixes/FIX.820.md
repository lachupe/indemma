---
id: "FIX.820"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.820 — Inventory: the character figure (equipment doll) must always be there; dragging onto it to wear and off it to the inventory
## Goal and scope

The user, 2026-12-03 (exact words):
> I do not like new inventory.
> I wanted character silhoute to always be there.
> This is important activity - to drag on it, to remove items and put them into inventory etc

The inventory window's newest layout hides the character figure (EquipmentDoll) in some state. Wanted: the figure is
always shown in the inventory window; dragging an item onto it wears/wields it, dragging from it to the inventory
removes it, as the main way of equipping.

## Acceptance

- The figure stands in the inventory window in every tab and size; wear by drag onto it, remove by drag off it.

## Validation

A smoke for the rule, and the user's look online.

## Decisions and evidence

- Crash log and the session's lines: <storage>/crash-1203/godot-0053.log (main 932113188, 2026-12-03 00:53).

- 2026-12-03, the user: "Can we rework the inventory dialog again?" (with FIX.820's words). Fable's crash analysis
  names the narrow/wide flip (hud.gd place_sheet :1089-1098, inventory_window.gd fit_doll :472-483) among the layout
  loop's sites; the rework comes after FIX.818's layout helper, on top of it.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: find which change hid the figure (git log on equipment_doll.gd / the inventory window), then a client slice
Blockers / unverified: none
