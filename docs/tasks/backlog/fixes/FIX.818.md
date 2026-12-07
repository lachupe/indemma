---
id: "FIX.818"
kind: "fix"
status: "needs-verification"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "27796cedc0d9 2026-12-03"
prove_by: "equipment_doll_smoke,test_layout_signals_contract.py"
stage: "shots"
branch: "fix/doll-crash-818"
stage_note: "Proof deferred: native core required; runs on the test machine. Recorded prove checks pass on 2bf649aade; standalone exit LEAK failure waits for FIX.986. Record-only handoff; no rerun."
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

- 2026-12-03, the cause, reproduced headless (tests/equipment_doll_smoke.gd, layout_loop(); the old code prints the
  user's "Failed method: CanvasItem::_redraw_callback. Message queue out of memory", hundreds of "Object was deleted
  while awaiting a callback." and signal 11): InventoryWindow.fit_doll() read the columns' own widths, which the box
  rounds by the stretch ratio it had just written (doll column 657 or 658 px at a 1060 x 860 sheet), so the share
  flipped between 3.595 and 3.644 (over its 0.01 tolerance) every lap; the body's and doll's `resized` each queued
  `fit_doll.call_deferred()`, and Godot runs deferred calls queued in a flush in the same flush: one frame that never
  ended until the 32 MB queue was full, and the engine's report of it crashed. place_cells:291 was only the caller
  whose redraw push found the queue full. No freed cell: the doll never frees one; place_cells cannot size the doll
  (a plain Control). The loot changed the carried list and so the sizes that started it.
- The fix: fit_doll() reads the body's width (which its write cannot move); every deferring layout handler goes
  through LayoutOnce (src/runtime/hud/layout_once.gd: once per frame, at most 8 laps, one warning): the doll's fitting,
  Hud.queue_layout(), the sheet's placing, WindowPlace's placing, the info panel's minimum; place_cells() does nothing
  for the same size. tests/test_layout_signals_contract.py forbids a raw call_deferred/set_deferred in a resized or
  minimum_size_changed handler. The queue limit is not raised.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: branch fix/doll-crash-818
Implemented: fit_doll's input; LayoutOnce for deferring layout handlers; place_cells once per size; contract test
Validation: equipment_doll_smoke (red on main: the crash; green here); test_layout_signals_contract
Next action: land; the user's look online (loot, then open the inventory)
Blockers / unverified: hud.gd's synchronous layout() handlers (frame_effects, effects, console) are unchanged
## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: read equipment_doll.gd around place_cells and who frees cells; reproduce in a smoke
Blockers / unverified: none

## Retake 2026-12-03

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No room and no picture: a crash fix (signal 11 in EquipmentDoll.place_cells on opening the inventory after looting); a still cannot show it.
Missing view: Not a room: live check in the game (loot an item, then open the inventory in the same moments: no crash) or the record's named smoke via verify_tickets.py prove FIX.818 (the record names no test yet).
