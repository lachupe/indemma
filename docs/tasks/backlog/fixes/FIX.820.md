---
id: "FIX.820"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "adbfbb82cf9e 2026-12-03"
stage: "user"
branch: "fix/inventory-rework-820"
stage_note: "live shots pass (figure always there); drag by the user's hand"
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

- 2026-12-03, the worker: "new inventory" is FEAT.434 (landed 2026-12-01; archived lachupe/mume3d cf3748bfa, smoke
  96f18c13d): InventoryWindow.fit_width() from SheetHost.fit_width() in Hud.place_sheet() turned the window "narrow"
  under wide_least() (doll 312 + carried list + the Room drawer's 210 when open) and then showed one column behind an
  Equipment / Carried switch, Carried first; give mode forced Carried. At the user's 1280 x 1040 (room card and
  minimap beside the sheet) the window was narrow, so the doll was hidden; opening the Room drawer or give mode hid it
  too. The tabs never hid it.
- The rework: the switch, fit_width(), wide_least(), set_narrow(), show_view() and SheetHost.fit_width() are deleted;
  the doll always stands beside the carried list. A narrow sheet shrinks both columns to their least
  (InventoryWindow.DOLL_LEAST 0.45 of the doll's design, 234 x 306; CARRIED_LEAST 250 px; the list's two tool rows
  wrap, HFlowContainer); narrower still the sheet runs over the minimap as Hud.sheet_region() already allows, never
  over the room panel. A drop on the figure between the cells goes to the first free cell the item is made for
  (EquipmentDoll.figure_cell(), the window's hints()); the command mapping (inventory_model.gd) is unchanged.

## Live evidence 2026-12-03

Live test 2026-12-03 10:14-10:19 CET, Idwar online on Indemma's main of that morning through the sandbox MMapper (release build session).
PASS: the inventory shows the figure beside the carried list with the Ground drawer open and listing a torch in Market Square #119803 (<storage>/play-test/runs/2026-12-03-shots/01-inventory-market.png, 03-ground-open.png); after `get torch` and `hold torch` the torch stands in the figure's right hand and the drawer reads Ground (0) (<storage>/play-test/runs/2026-12-03-shots/05-torch-held.png).
Not driven: drag to and from the figure (the live driver has no drag, FEAT.264); a click selects and the window says "Drag to Inventory to pick up". The user's hand for drags.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: fix/inventory-rework-820
Implemented: the doll always beside the carried list (switch deleted, least widths, wrapping tool rows); a drop on the figure wears
Validation: inventory_layout_smoke (50 checks), equipment_doll_smoke (376) pass; inventory_smoke in the gate
Next action: land; the user's look online (drag onto the figure, the narrow sheet at 1280 x 1040)
Blockers / unverified: no picture yet (packages ran all night: no capture while a package runs); FIX.819 left for a live test
