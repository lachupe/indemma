---
id: "FIX.921"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ea40ecb9e65f 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11, test-only: python3 tools/verify_tickets.py prove FIX.921 (no pictures)"
prove_by: "equipment_doll_smoke,inventory_actions_smoke"
---

# FIX.921 — Inventory does not work, or not when the character wears no equipment
## Goal and scope

The user, 2026-12-03, from their install on a second Windows machine (a development build; request bd3d7347, room Cockfighting Grounds (3930)):
"inventory either does not work at all or does not work wher i have no equ"

The inventory window shows nothing or does not respond, possibly only when the character wears no equipment. Reproduce with an empty equipment list (a naked character) and with items carried; check FIX.818 (the crash in EquipmentDoll.place_cells after looting) as a likely relative.

Picture: keep/finds/request-pictures/bd3d7347b78ad9bb518f8a4c93211a02.webp

## Acceptance

- With no equipment worn, the inventory opens, lists the carried items and every action on them works.
- A smoke covers the empty-equipment case.

## Validation

quick_gate; the related smoke.

## Decisions and evidence

Filed 2026-12-05 by hand from the Worker request (not a map edit, so not through finds.py accept).

## Handoff / resume

Updated: 2026-12-10 CET
Commit: branch fix/921-inventory (ticket text only)
Implemented: nothing in code: the report is the FIX.818 incident, already fixed (27796cedc0)
Validation: reading only; the guards are on main: inventory_actions_smoke check_nothing_worn (b5f62f2779), equipment_doll_smoke layout_loop (no equipment, 84 sheet sizes)
Next action: close as a duplicate of FIX.818 (the user's look online, loot then open the inventory, covers both)
Blockers / unverified: no live look with a naked character; the picture shows only the room

Evidence: the request was created 2026-12-02T23:50:03Z (00:50 CET), the FIX.818 crash log is 00:53 CET the same night, and FIX.818 landed at 01:29 CET. The freeze (a layout loop that filled the message queue) does not depend on what is worn; "no equ" was the user's guess. MMapper publishes an empty Char.Equipment for "You are using: Nothing." and counts it as the answer to the command, so the refresh equipment, then inventory, does not stall; no empty-list path was found in CharItems, InventoryModel, Inventory or EquipmentDoll.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (ea40ecb9e6 2026-12-10 FIX.921: the report is the FIX.818 freeze; the ticket records the evid); not re-verified by picture.
