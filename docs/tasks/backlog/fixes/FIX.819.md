---
id: "FIX.819"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "de598bd2ce9e 2026-12-03"
stage: "shots"
branch: "fix/loot-819"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.819 on a main checkout with a Godot slot"
prove_by: "inventory_actions_smoke,inventory_smoke"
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
Commit: branch fix/loot-819 (on fix/inventory-rework-820)
Implemented: a corpse or a container lying here is a tab of the inventory (Ground drawer Look in / Get all, or any
look into it from the room menu); its rows drag to the carried list (`get <item> <n.corpse>`) or onto the figure (get,
then wear/wield/hold); Get all on the tab; a ground thing onto the figure (get, then wear/wield/hold); pickups no longer
wait for a fresh room listing (MUME's get/drop replies update the Ground list at once), and the player's Look in and Get
all go in a fight. One take builder: SubjectVerbs.take_from()/get_all_from()/item_target() (facts row loot.take_command);
LootRows.from_items() deleted. The floor's takes too: SubjectVerbs.pick_up()/pick_up_all()
(ground_loot.gd, the room card, the Ground drawer), and the Ground drawer's ground_target() is LootRows.plain_target()
over the Ground list (one rule; MMapper's keyword names a thing it gave no name for).
Validation: tests/inventory_actions_smoke.gd check_loot() (fed Room.Contents, Char.Container where "here", Char.Command/Item).
Next action: the user's look online (loot a corpse by drag, to the figure, Get all, in a fight).
Blockers / unverified: live MUME replies to `examine <corpse>` and `get <item> <n.corpse>` through MMapper (target
pairing of the "here" listing with the room object) not tried live; loot_dialog.gd not touched (slice E's).
