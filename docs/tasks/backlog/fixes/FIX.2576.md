---
id: "FIX.2576"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixes"
verification: {"test": "The first wall cuts on workers do not crash"}
topic_plan: "self"
fast_check: "kit_box_piece_smoke"
deep_check: "side_draw_smoke, wall_kits_smoke, way_object_rows_smoke"
review: {"reviewer": "indemma-reviewer a2cc5f196b7227df2 (independent, read only)", "model": "opus", "day": "2027-01-02", "sha": "14edbfd182a2", "verdict": "land", "check": ["kit_box_piece_smoke"], "source": "storage/topics/bugfixes-session-0102/review.md", "topic": {}, "recorded_by": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"}
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
stage: "handed-over"
branch: "fix/wall-cut-crash-0102@14edbfd182a2499ce5c862824065e800081dea71"
worktree: "mume3d-bf-crash-0102"
stage_note: "ready for coordinator, no bake"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-crash-0102", "branch": "fix/wall-cut-crash-0102@14edbfd182a2499ce5c862824065e800081dea71", "started": "2027-01-02T17:53:10Z"}
---

# FIX.2576 — The game can crash (signal 11) when a wall piece is cut on a background thread as a room loads
## Goal and scope

Request: reported by another session from an off-screen capture on 2027-01-02; taken at the request of the session Orga small, before release 0.6.3.
Outcome: the first wall pieces cut on worker threads cannot bring the game down. No baked data changes.
Depends on: none
Constraints: godot#124010 as in docs/current/architecture.md (Workers, FanOut); no retry or delay that only hides it.

Fact and owner: none new

## Acceptance

- The cutter, freshly compiled and run by 8 threads at once, survives many rounds; whether the old one dies in the same run is noted below.
- The pieces drawn are the same as before.

## Validation

Fast: kit_box_piece_smoke. Deeper: side_draw_smoke, wall_kits_smoke, way_object_rows_smoke.

## Decisions and evidence

The propagate_notification error is not the cause: SceneTree sends NOTIFICATION_CRASH to the root from the thread that crashed, so it is the crash handler's own print (as in FIX.855 and FIX.2129).
Cause, read in Godot 4.7.2's gdscript_vm.cpp (OPCODE_OPERATOR): the first run of an untyped operator writes its operand types before the function to call, and other threads read both without the lock (godot#124010). way_object.gd:1707 compares `arrays[...] != null`, such an operator. SideKitDraw.cut_ahead() starts several cuts at once with no first-run key, so two workers can meet there on the first room after the start. That this hit the reported run is inferred: same one-line C++ trace as FIX.2129, once, on the first room.
Fix: cut_ahead() runs the whole cut once on the main thread before its first worker (as DeckJob.warm() does), on a small made-up wall that goes through every step, the far levels included. About 15 ms, once.
Measured 2027-01-02, the cut functions compiled afresh each round and run by 8 threads, 3000 rounds a run: with no first cut 9 of 9 runs crashed (signal 11, or a double free), with one first cut 9 of 9 survived. Replacing the `!= null` tests by type tests did not help (3 of 3 still crashed without a first cut), so that edit was dropped. The probe covers the cut functions, not the far levels after them. That the reported crash was this race stays inferred.

## Handoff / resume

Updated: 2027-01-02
Commit: fix/wall-cut-crash-0102 @ 14edbfd182a2499ce5c862824065e800081dea71
Implemented: SideKitDraw.warm_cut(), called by cut_ahead(); kit_box_piece_smoke cuts_start_warm().
Validation: kit_box_piece, side_draw, wall_kits, way_object, scripts_compile, architecture smokes pass; landing gate running.
Next action: review and gate, then landing once the store move is on main.
Blockers / unverified: the reported crash itself was not reproduced in the game.

## Evidence 2027-01-02

Seen once, in an off-screen capture of main c625f2ff3c (RTX 3060 Ti, Forward+), on the first room after the start, 118003 (Quiet Glade), while its land was built: first 'ERROR: /root: The caller thread can't call the function propagate_notification() on this node', then signal 11. Both backtraces are the same worker: way_object.gd:1707 cut_to_window, side_kit_draw.gd:181 ended_square, :170 cut_module, :162 _cut_into, workers.gd:92 _timed. So a wall module cut off the main thread. Memory was short at the time (swap 6.3 GB, 4 GB free), which may matter. The same list's second half ran to the end in a new process without it; a retake of the same first views is running and shows whether it repeats. Log: storage/topics/crash-wall-cut-0102/godot-first-run.log.

## Retake 2027-01-02

Same views again: no crash, 14 of 14. This time no swap and 9.4 GB free.

## Independent review 2027-01-02 · 14edbfd182a2 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 14edbfd182a2
- verdict: land
- check: kit_box_piece_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f
