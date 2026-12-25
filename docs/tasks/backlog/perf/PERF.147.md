---
id: "PERF.147"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "numbers in the acceptance read back from the laptop log"}
topic_plan: "self"
fast_check: "unit test named in Validation"
deep_check: "laptop run read back with the commit"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
landed: "8a59ba589c80 2026-12-18"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

Fast: `tests/keeper_in_view_smoke.gd` (the pointer's pick `CommandRunner.object_at` equals the click's `thing_at` on the keeper and each heap picture, is `OWN_FIGURE` on the player's own figure, and on bare ground is empty with no room in its context while the click picks the room) plus a timed scope around the pointer step (explorer.pointer owner). Deep: a laptop walk of 60 s recorded with the commit, compared with the log above. Regression: arch p50 for the same owner does not rise.

## Decisions and evidence

Measured 2026-12-17: explorer.pointer 5.4 s over 449 sampled frames (avg 12.5 ms, in 437 of 449 frames), the largest steady main-thread owner after draw (19.4 s). Source: the report above. Cause not yet read: first action is to read what the pointer does each frame (picking against room shapes?) and whether it can run on change only.

Cause read 2026-12-17 (fix/pointer-1217): `WorldHover.update` ran the click's whole pick (`CommandRunner.thing_at`) every frame, ending in `room_menu.room_at_screen` (up to eight `GroundField.surface` steps and `RectIndex.pick`), and threw the room away. The hover now calls `CommandRunner.object_at` (figure, loot, own figure, container, door), still every frame. Arch, laptop preset, forward_plus, 60 s Bree walk, same probe: explorer.pointer avg 0.315 -> 0.109 ms, p50 0.302 -> 0.091, p99 0.706 -> 0.245. A 117-point sweep picks the same before and after.

Review (F6): in orbit view the land snapshot is built earlier in the frame by the camera step, so it is not the pointer's cost. The fix removes about 65% on arch; scaled linearly the laptop's 12.5 ms would fall only to about 4.3 ms. The pointer's 40x laptop-to-arch ratio, against about 17x for the other owners, points to a laptop-specific cost in or around this scope (the room pick settling slower on the laptop's land, or a blocking display or cursor call, or a stall landing in the scope). The next laptop run records the PART timings of the pointer probe (`<storage>/loading-1216/pointer/pointer.gd`) so the remaining split is measured. This ticket stays open until the laptop is under 2 ms average and 5 ms p99; it is not counted under PERF.149.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: records/laptop-run-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the hover picks objects only (fix/pointer-1217)
Validation: arch before and after above; keeper_in_view_smoke and wave5_ux_smoke pass
Next action: the laptop 60 s walk with the pointer probe's PART lines, read back against the acceptance
Blockers / unverified: the laptop numbers

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
