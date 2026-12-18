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
The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Outcome: The land fill stays inside the time it is allowed per its budget on the laptop (and elsewhere), or its allowance is derived from what the frame can bear. Excluded: raising the allowance to hide the overrun (ADR 0019).
Depends on: Related: PERF.14 (room building off the main thread), PERF.140 and PERF.141 (runtime-built study tickets on branch records/runtime-built-1217), PERF.99 (long frames).
Constraints: ADR 0019; ADR 0404 (everything ready before play).

Fact and owner: none

## Acceptance

- On the laptop, the log line `the fill ran X ms of the Y ms it was allowed` has X no more than 1.25 x Y (4694 of 2015 ms, 2.3x, before).
- No frame in the land build exceeds 100 ms from the fill (frames 125, 126, 128 were 391-2460 ms before).
- The same line on arch stays at or under its current ratio.
- Failure case: a smaller overrun obtained by building fewer rooms, or a larger allowance, does not count.

## Validation

Fast: the map_window fill budget unit test. Deep: a laptop start with the line read back from the log, with the commit. Regression: arch start line.

## Decisions and evidence

Measured 2026-12-17: 112 rooms in 35146 ms over 294 frames; fill 4694 ms of 2015 ms allowed; frame 125 2194 ms (step.land 1140, view.minimap 326, terrain.rings 217); frame 128 391 ms (room.shell 207, kit.load 107). The minimap part belongs to the minimap tickets (PERF.144/145 were named in the brief but are not in this checkout's backlog or any branch seen).

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: records/laptop-run-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: none (record only)
Validation: none yet
Next action: Read src/runtime/world/map_window.gd fill allowance (line ~1260) and what a step is allowed to overrun by.
Blockers / unverified: none
