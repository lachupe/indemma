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
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
stage: "in-progress"
branch: "fix/wall-cut-crash-0102"
worktree: "mume3d-bf-crash-0102"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-crash-0102", "branch": "fix/wall-cut-crash-0102", "started": "2027-01-02T16:40:10Z"}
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
Fix: cut_ahead() runs the whole cut once on the main thread before its first worker (as DeckJob.warm() does), and cut_to_window() tests types instead of comparing with null.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence 2027-01-02

Seen once, in an off-screen capture of main c625f2ff3c (RTX 3060 Ti, Forward+), on the first room after the start, 118003 (Quiet Glade), while its land was built: first 'ERROR: /root: The caller thread can't call the function propagate_notification() on this node', then signal 11. Both backtraces are the same worker: way_object.gd:1707 cut_to_window, side_kit_draw.gd:181 ended_square, :170 cut_module, :162 _cut_into, workers.gd:92 _timed. So a wall module cut off the main thread. Memory was short at the time (swap 6.3 GB, 4 GB free), which may matter. The same list's second half ran to the end in a new process without it; a retake of the same first views is running and shows whether it repeats. Cause not known. Log: storage/topics/crash-wall-cut-0102/godot-first-run.log.

## Retake 2027-01-02

Same views again: no crash, 14 of 14. This time no swap and 9.4 GB free.
