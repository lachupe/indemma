---
id: "FIX.2129"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The crash's cause is named, or the runs tried are listed"}
topic_plan: "self"
fast_check: "chosen with the cause"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "084584f5c239 2026-12-28"
landed_work: "6346a0134b8d"
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "084584f5c239", "verdict": "land", "check": ["fan_out_smoke"], "source": "storage/bugfixing-ten-1227/review-2129.md (judged as 5320798175, the same change)", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "084584f5c239 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2129 — Signal 11 in a picture run while land builds: tile_store.gd section() read from a pool thread (seen once, memory low)
## Goal and scope

Request: found during FIX.2011 on 27 Dec 2026: a picture run on the rented machine died with signal 11 while the land was building.
Outcome: find why a pool thread's read of tile_store.gd section() (from room_fill.gd _whole_tile / _read_at) can crash, and cure it where it arises. Not FIX.855 (another crash; its propagate_notification line is the crash handler's own print). Seen once, with low memory (available_mb=540); cause unproven.
Constraints: prove the cause or reproduce it before changing code; no retry, delay or memory limit that only hides the crash.

## Acceptance

- The cause is named with its proof: which shared state the pool thread reads and who else writes or frees it, or evidence that memory ran out.
- A test or repeatable run fails before the cure and passes after it. If it cannot be reproduced, the ticket says so with the runs tried.
- Rooms still fill from the land tiles off the main thread, with no new hitch while the land builds.

## Validation

Chosen with the cause; at least a repeat of the failing picture run (#view during "Building the land") and the landing gate. Log: storage/rented/results/probe-2011-models-1227-1227-145404-2352915/run.log

## Decisions and evidence

See Handoff.

2026-12-28: Godot 4.7.2 fills the cache of an untyped operator on its first run and reads it without a lock (godot#124010); tile_store.gd:248 `opened == null` compiled to one. Probe (tools/operator_race_probe.gd at 62d3fee5e4, rented machine, 8 threads): `handle == null` dies with signal 11 before round 1000 with the same one-line C++ trace as the picture run (libc +0x45330); `not is_instance_valid(handle)` survives 20000 rounds. The crash was not reproduced in the game itself, so that this was its cause stays inferred.
Fixed on fix/bugfixing-ten-all-1228 at 90fbf8b1b3. Left: tile_store.gd:433 `count_indices % 3` is such an operator too, in release exports only; two labels, the main thread and JobQueue jobs can still meet on other cold operators.
Reviews and logs: storage/bugfixing-ten-1227/review-2129.md and 2129/.

## Handoff / resume

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-bake-1228
Implemented: is_instance_valid() in place of == null on pool threads (tile_store.gd, room_fill.gd, room_sink.gd); FanOut.start() holds back all but a label's first group
Validation: Engine probe, 8 threads, two runs: == null crashed with the ticket's C++ trace, is_instance_valid() survived 20000 rounds. The crash itself was not reproduced in the game. fan_out_smoke: green in one gate, red once in the next with the same code; that fault is older than this change (FIX.2141, old and new code stuck alike). Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: tile_store.gd section(): `% 3` on a count stays the same kind of operator in a release build. Needs a bake (steps 8f, 8g, 8t).

## Crash seen 2026-12-27

seen once, memory low (available_mb=540 at view_shown). Cause unproven; not fixed; unassigned. Log: /home/aza/mume/storage/rented/results/probe-2011-models-1227-1227-145404-2352915/run.log Run: picture run on the rented machine, branch probe/2011-models-1227 @ e4475aa12c179e13c7844183a0526b27690aa76f (a print-only probe), during #view while "Building the land: 172 rooms". ``` ERROR: /root: The caller thread can't call the function `propagate_notification()` on this node. Use `call_deferred()` or `call_deferred_thread_group()` instead. at: propagate_notification (scene/main/node.cpp:2578) handle_crash: Program crashed with signal 11 Engine version: Godot Engine v4.7.2.stable.official (ed1daf0bf001b61586d9930840f2f1394092c079) GDScript backtrace (most recent call first): [0] section (res://src/shared/map/tile_store.gd:248) [1] _whole_tile (res://src/runtime/rooms/room_fill.gd:658) [2] _read_at (res://src/runtime/rooms/room_fill.gd:818) ``` FIX.855 is another crash; its record says the propagate_notification ERROR line is the crash handler printing from a pool thread, so that line is not the cause.

## Independent review 2026-12-28 · 084584f5c239 · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 084584f5c239
- verdict: land
- check: fan_out_smoke
- source: storage/bugfixing-ten-1227/review-2129.md (judged as 5320798175, the same change)
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
