---
id: "PERF.148"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "numbers in the acceptance read back from the laptop log"}
topic_plan: "self"
fast_check: "unit test named in Validation"
deep_check: "laptop run read back with the commit"
---

# PERF.148 — The land fill ran 4.7 s of the 2.0 s it is allowed on the laptop
## Goal and scope

Request: Found in the laptop run of 2026-12-17: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, vulkan/mobile, render scale 0.7, BALANCED power mode; the laptop crashes in performance mode, so balanced is the standing condition, not a ticket). The log line: "Built the land: 112 rooms in 35146 ms over 294 frames; the fill ran 4694 ms of the 2015 ms it was allowed".
The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit", then on the room build: "What can we do about this??".
Reading: the building itself was 4.7 s; the 35 s of wall time came from pacing it at a per-frame slice (about 7 ms) while the laptop's frames ran at about 10 fps, GPU-bound (the main thread waited 9.7 s on the GPU over the sample).
Outcome (the coordinator's brief from that ask, 2026-12-17): (1) at the start and on a relocation the view is held while the pending rooms are built without the per-frame slice, bounded only by keeping the window responsive, so the view opens complete; (2) while walking the fill's slice is sized from the frame's real headroom: where the frame is GPU-bound and the main thread waits on the GPU, the fill may use that waiting time, never lengthening a CPU-bound frame; (3) no frame from the fill over 100 ms. Then, the same evening, the user's change of plan (relayed by the coordinator): the lasting fix (rooms as chunks, nothing built during play) instead of pacing tweaks; (2) is not built, (1) lands as built so far, the rest goes to that fix. Excluded: raising a fixed allowance to hide the overrun (ADR 0019); building fewer rooms.
Depends on: Related: PERF.14 (room building off the main thread), PERF.140 and PERF.141 (runtime-built study tickets on branch records/runtime-built-1217), PERF.99 (long frames).
Constraints: ADR 0019; ADR 0404 (everything ready before play).

Fact and owner: none

## Acceptance

What this ticket delivers (narrowed 2026-12-17 by the user's change of plan, relayed by the coordinator; review ~/mume/storage/reviews/perf148-review.md F1):
- At the start and on a relocation (and a frame switch reached by relocating with nothing cached) the view is held until the window's rooms are built: the `Built PLACE ...` line says `0 of them with the view shown`, and its wall time T is shorter than main's for the same relocation (Bree 117089, forest 6321; laptop log read back with the commit).
- A step from a neighbouring room never holds, also into an uncached house or cave; a step during a hold ends it.
- The hold always ends: when the rooms are built, on a step, on a fight or an enemy online, after `HOLD_MOST_MSEC` = 10 s, and when the window leaves the tree; the line `The view of PLACE shown before it was built: WHY` says which.
- No frame that is not held is longer than before: the frame target and slice of every mode but `hold` are main's.
- Moved to the rooms-as-chunks ticket FEAT.664 (feat/room-chunks-1217): no frame from the fill over 100 ms (single pieces run past it: room.shell 207 ms on the laptop, cover.settle tails 126 ms on the test machine), the fill's overrun ratio, and building nothing during play.
- Failure case: a smaller overrun obtained by building fewer rooms, or a larger fixed allowance, does not count.

## Validation

Fast: tests/arrival_hold_smoke.gd (the hold's trigger and every release) and tests/frame_budget_smoke.gd (check_hold, check_view_hold, the 120 fps target). Deep: a laptop start with the line read back from the log, with the commit. Regression: arch start line.

## Decisions and evidence

Measured 2026-12-17: 112 rooms in 35146 ms over 294 frames; fill 4694 ms of 2015 ms allowed; frame 125 2194 ms (step.land 1140, view.minimap 326, terrain.rings 217); frame 128 391 ms (room.shell 207, kit.load 107). The minimap part belongs to the minimap tickets (PERF.144/145 were named in the brief but are not in this checkout's backlog or any branch seen).

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: perf/room-build-1217 (SHA in the hand-over)
Implemented: the view hold (item 1). `MapWindow.note_building()` fires when a step leaves more than half of the window and at least 30 rooms to build and the body is not walking (the start, a relocation in the same frame, an uncached frame switch); `ViewHold` draws the view through a camera of cull mask 0 (sky only; pipelines keep compiling) until `note_built()`; `FrameBudget` mode `hold` gives the stream `FILL_MOST_USEC` = 50 ms less the base held time a frame. The `Built` line adds `S of them with the view shown`. Fact `view.arrival_hold` (PERF.141's one hold owner). Not built, by the user's change of plan: the GPU-wait slice for walking (item 2; tried on the branch: on the test machine Xvfb's serial copy looks like a wait and lending it lengthened walking frames, 66 -> 40 fps; reading the GPU's measured time instead did not lengthen them).
Validation: tests/frame_budget_smoke.gd (check_hold, check_view_hold). Measured on the test machine, Laptop preset, Mobile, Xvfb, warm, the machine loaded by a bake (load 13-25; numbers relative), tour <storage>/loading-1216/roombuild (relocations to Bree 117089 and forest 6321), before = 056e340304 in its own worktree, after = this branch:

| run | Bree 106 rooms | forest 122 rooms |
|---|---|---|
| before2 0.7 | 11801 ms / 146 frames; fill 2443 of 1504 ms | 22901 ms / 223 frames; fill 3930 of 2152 ms |
| after2 0.7 | 5606 ms / 56 frames, 0 shown; fill 2145 of 1685 | 6315 ms / 59 frames, 0 shown; fill 2028 of 1488 |
| after3 0.7 | 4515 ms / 43 frames, 0 shown; fill 1703 of 1350 | 5552 ms / 56 frames, 0 shown; fill 1666 of 1496 |
| before2 2.0 1440p | 6337 ms / 114; fill 1542 of 1110 | 8218 ms / 134; fill 1818 of 1177 |
| after2 2.0 1440p | 4718 ms / 48, 0 shown; fill 1623 of 1447 | 7758 ms / 78, 0 shown; fill 2244 of 1723 |

Where the laptop's 35 s went: 4.7 s of building paced at about 7 ms a frame (2015 ms allowed over 294 frames) while each frame took about 120 ms of wall time (GPU-bound, about 10 fps); the wall time is frames x frame length, not the building. On the test machine the same pacing gave 146-223 frames at 80-100 ms each; held at 50 ms a frame it takes 43-59 frames. Plan-not-ready gaps are small: 0-3 frames a build stopped with nothing ready, at most 2-11 rooms waiting for their plans. Main-thread cost by scope in the build's long frames (before, 491 frames logged): props.nodes 1519 ms, fill.ladder 1162, land 1104, kit.mesh 768, room.ground 455, minimap 450, props.slot 379, room.sides 360, dress.gather 326, room.props 288, room.shell 280; by owner fill.ahead 975, cover.settle 621, reach 349, land.ring0 343, fill.warm 335, grass.settle 248. Held (after, 86 frames): fill.ladder 562, props.nodes 444, kit.mesh 358, land 350, minimap 267, room.sides 148, cave_shell 136, room.shell 117, room.ground 115.
Next action: the lasting fix the user chose (rooms as chunks, nothing built during play); the hold stays the one owner of when a new place shows. The laptop run reads the `Built` lines back.
Blockers / unverified: item 3 (no frame from the fill over 100 ms) is not met by pacing: single pieces run past it (laptop room.shell 207 ms; test machine cover.settle chunk tails up to 126 ms with a 4 ms slice, 89-115 ms in held frames as 50 ms plus a tail). The laptop numbers are not measured yet.
