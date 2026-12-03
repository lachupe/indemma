---
id: "FIX.819"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.819 — Looting did not work (live, 2026-12-03)
## Goal and scope

The user, 2026-12-03 (exact words): "Looting something did not work." Before the crash of FIX.818. Read the session's
log (<storage>/crash-1203/godot-0053.log) for what was sent (get/loot from a corpse or the ground, the drag from the
ground or corpse cell) and MUME's answer; find whether the client sent the wrong command, nothing, or MUME refused.

## Acceptance

- Looting from a corpse, the ground and a container works from the inventory's ground/room side and by drag.

## Validation

A smoke for the rule, and the user's look online.

## Decisions and evidence

- Crash log and the session's lines: <storage>/crash-1203/godot-0053.log (main 932113188, 2026-12-03 00:53).

- 2026-12-03, the worker (FIX.820's branch): the log does not show the loot. godot-0053.log has no command and no
  MUME line (the client writes neither there); the session's other files (play.log, command-history.json) hold only
  the collector's own quiet examines (00:50:56 "examine corpse") and typed `equ`, `i`. What was sent and MUME's
  answer are not recorded anywhere (Inventory.operations keeps last_command/last_lines in memory only).
- What the code says, for the live test: the inventory window has no way to loot a corpse or room container.
  InventoryModel.set_container() drops every listing with where == "here" (the room's own view shows it), so a
  corpse's contents never become a tab; the Ground drawer's menu on a corpse offers consider/butcher/scalp, no Look in
  or Get all; LootRows.from_items() ("for the corpses and containers the dialog is to serve later") has no caller. A
  ground thing dropped anywhere but the carried list is refused (InventoryWindow.can_transfer()), and after a get or
  drop every pickup waits for a fresh room listing, which request_ground() does not ask for during a fight, a drag or
  an operation. The 3D room's container menu and card (container_view.gd) do loot a corpse (get all 2.corpse; get
  <item> 2.corpse after a look in); the ground loot dialog (ground_loot.gd) takes from the floor only.
- Fix left for the live test: which path the user took decides it. The likely client fix: a room-container tab in
  the inventory (keep "here" listings under a tab whose target is MMapper's "2.corpse"), Get all and a drag out
  sending "get <item> 2.corpse". A smoke for the ground drawer's get stands (inventory_smoke: get helmet, get 2.helmet).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: live test: which loot path the user took (inventory Ground drawer, a corpse, the 3D room menu, the loot
dialog) and MUME's answer; then the room-container tab above
Blockers / unverified: none
