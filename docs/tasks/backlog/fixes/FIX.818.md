---
id: "FIX.818"
kind: "fix"
status: "open"
priority: "P0"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.818 — Crash (signal 11) in EquipmentDoll.place_cells on opening the inventory after looting
## Goal and scope

The user, 2026-12-03 (exact words): "When i looted something and opened the inventory - it crashed, i think".
The game's log: "handle_crash: Program crashed with signal 11", GDScript backtrace `[0] place_cells
(res://src/runtime/hud/equipment_doll.gd:291)` (the loop over `cells` setting each cell's size and position). A
signal 11 from GDScript points at a freed or half-built Control in `cells` (a cell freed while the doll re-laid out after
the loot changed the equipment/inventory), or a recursion through size/position change signals. Find the cause, remove
it at its source (one place that builds and frees cells; place_cells only over live cells), and a smoke that loots
(feeds Char.Items changes) and opens the inventory in the same frames.

## Acceptance

- Looting then opening the inventory never crashes; the smoke reproduces the order of events of the log first.

## Validation

A smoke for the rule, and the user's look online.

## Decisions and evidence

- Crash log and the session's lines: <storage>/crash-1203/godot-0053.log (main 932113188, 2026-12-03 00:53).

- 2026-12-03, the user pasted the console tail before the crash: "Failed method: CanvasItem::_redraw_callback. Message
  queue out of memory. ... Try increasing 'memory/limits/message_queue/max_size_mb'", then about 150 lines of "Object
  was deleted while awaiting a callback.", then signal 11 in place_cells (equipment_doll.gd:291), run.sh "Aborted (core
  dumped)". So the crash follows a flood of queued calls. The likely loop, to prove first: EquipmentDoll connects
  `resized` to place_cells (equipment_doll.gd:132); place_cells sets every cell's custom_minimum_size and size, the
  figure frame's and both_target's, then queue_redraw(); if a cell's or the doll's new minimum makes its parent
  container resize the doll again, resized fires again, every frame or faster, filling the message queue, until a cell
  freed by the inventory's rebuild after the loot is touched. The fix removes the loop at its source (place_cells
  must not change what decides the doll's own size; lay out once per size change, guarded against re-entry), and a smoke
  asserts that one size change calls place_cells once and the message queue stays flat.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: read equipment_doll.gd around place_cells and who frees cells; reproduce in a smoke
Blockers / unverified: none
