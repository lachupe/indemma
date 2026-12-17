---
id: "FIX.1236"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "numbers in the acceptance read back from the laptop log"}
topic_plan: "self"
fast_check: "unit test named in Validation"
deep_check: "laptop run read back with the commit"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
stage: "gate"
branch: "fix/sound-preload-1217"
assignment: {"session": "f0ffa217-da62-406a-9669-09db27bf1a09", "machine": "archalpha", "started": "2026-12-17T22:05:56Z"}
---

# FIX.1236 — Sound beds and points are read after the Loading step: missing from the ADR 0404 preload list
## Goal and scope

Request: ADR 0404 (the user, 2026-12-16): "just make sure we always preload all models" and "A model read after the step ended is a bug: KitLoad counts it". Found in the laptop run of 2026-12-17: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, vulkan/mobile, render scale 0.7, BALANCED power mode; the laptop crashes in performance mode, so balanced is the standing condition, not a ticket).
The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
The user, 2026-12-17, on the same run: "Interesting finds were the mouse pointer taking time, sounds files i guess too. Details props etc taking time too".
Outcome: Sound beds and points (field_night, wind_bare, stream, bird_field_1/2, forest, hills) join the Loading step's preload list, so KitLoad reads none after the step ended. Excluded: other warnings.
Depends on: Related: FIX.1198 (made-for and notable mob bodies read after Loading), PERF.127 (the models step).
Constraints: ADR 0404 (amended 2026-12-16); ADR 0019 (remove the cause: add them to the list, do not silence the warning).

Fact and owner: none

## Acceptance

- On the laptop and on arch a start plus a 5 minute walk logs no `read after the Loading step ended` line for any sound bed or point, and `after_ready` is 0.
- The Loading step's list covers every sound file the world can play (beds and points), checked by a test that compares the list with the shipped sound rows.
- Failure case: the warning suppressed or those names whitelisted does not count.
- One-session scope: add the sound rows to the preload list and the list-versus-rows test; arch start log shows no sound read-after-Loading line. The laptop run confirms afterwards.

## Validation

Fast: a test that the preload list holds every sound bed and point row. Deep: a tour on the laptop with after_ready read back. Regression: Loading time on arch (models stage) rises by under 1 s.

## Decisions and evidence

Seen 2026-12-17 in the laptop log: KitLoad warnings for field_night, wind_bare, stream, bird_field_1, bird_field_2, forest, hills read after Loading ended. The same run: models stage 69.0 s (PERF.127, PERF.131 evidence).
- Decided by the user, 2026-12-17: "Laptop has 32Gb, throw in more preloads, i guess." RAM may be traded for preloading on both machines (the laptop run used 6.6 GB RSS; storage/perf/laptop-run-2026-12-17-2123.md). Related: PERF.149, PERF.150.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: records/laptop-run-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: none (record only)
Validation: none yet
Next action: Find where the Loading list is built (kit_load.gd) and add the sound rows.
Blockers / unverified: none
