---
id: "PERF.147"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "numbers in the acceptance read back from the laptop log"}
topic_plan: "self"
fast_check: "unit test named in Validation"
deep_check: "laptop run read back with the commit"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
stage: "gate"
branch: "fix/pointer-1217"
assignment: {"session": "f0ffa217-da62-406a-9669-09db27bf1a09", "machine": "archalpha", "started": "2026-12-17T20:55:04Z"}
---

# PERF.147 — The explorer pointer costs 12.5 ms in 437 of 449 frames on the laptop
## Goal and scope

Request: Found in the laptop run of 2026-12-17: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, vulkan/mobile, render scale 0.7, BALANCED power mode; the laptop crashes in performance mode, so balanced is the standing condition, not a ticket).
The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
The user, 2026-12-17, on the same run: "Interesting finds were the mouse pointer taking time, sounds files i guess too. Details props etc taking time too".
Outcome: The explorer pointer's per-frame work on the laptop falls from an average 12.5 ms to under 2 ms. Excluded: the pointer's behaviour (hover, picking) stays as it is.
Depends on: none
Constraints: ADR 0019 (remove the cause, no workaround). The pointer must still follow the mouse every frame.

Fact and owner: none (runtime cost only)

## Acceptance

- On the laptop (Laptop preset, balanced mode) the sampled `frames*.jsonl` owner `explorer.pointer` averages under 2 ms and stays under 5 ms at p99 over a 60 s walk, against 12.5 ms in 437 of 449 frames (5.4 s of the sample) before.
- Hover and pick results are unchanged: the explorer pointer tests pass and a scripted pointer sweep selects the same rooms before and after.
- Failure case: a pointer that skips frames to save time (stale hover for more than one frame) does not count.
- One-session scope: the pointer step's own timed scope is read on arch (a headless or captured walk) before and after; the laptop 60 s walk is the confirming run, not a blocker for the fix.

## Validation

Fast: the pointer's unit test plus a timed scope around the pointer step (explorer.pointer owner). Deep: a laptop walk of 60 s recorded with the commit, compared with the log above. Regression: arch p50 for the same owner does not rise.

## Decisions and evidence

Measured 2026-12-17: explorer.pointer 5.4 s over 449 sampled frames (avg 12.5 ms, in 437 of 449 frames), the largest steady main-thread owner after draw (19.4 s). Source: the report above. Cause not yet read: first action is to read what the pointer does each frame (picking against room shapes?) and whether it can run on change only.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: records/laptop-run-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: none (record only)
Validation: none yet
Next action (one session, small worker): Read src/runtime/app/map_explorer.gd pointer step, find the per-frame cost, change it to work on movement only.
Blockers / unverified: none
