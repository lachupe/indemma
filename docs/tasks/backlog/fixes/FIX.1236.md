---
id: "FIX.1236"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "numbers in the acceptance read back from the laptop log"}
topic_plan: "self"
fast_check: "unit test named in Validation"
deep_check: "laptop run read back with the commit"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
landed: "466a7d58c21b 2026-12-18"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

Evidence on arch, 2026-12-17 (perf tour, the shire and east_of_bree legs, preset full, gpu off screen, with `--sound`; main d3ebe4a31d against this branch; the runs alternated, one Godot at a time; storage/perf/tour/runs/2026-12-17-23*-FIX.1236-loud-*):
- Main: 9 `models list misses` lines in each of 3 runs, all sound (beds/cave, field_day, field_night; places/shop, inn; points/creaking, forge, trickle; zones/areas/bree.mp3), read_after_play=9, the tour fails on them. Branch: 0 lines and read_after_play=0 in each of 3 runs.
- Loading step (loading_ms): main 31546, 43673, 16514 (median 31.5 s); branch 26453, 31576, 36045 (median 31.6 s). Models stage ms: main 17354, 30236, 14087; branch 18629, 25208, 24774. Load average 11 to 22 from other jobs during every run, so the tours cannot resolve 1 s either way.
- The added files measured alone: the 342 added files (314 sound, 28 guide pictures), loaded one after another on one thread with ResourceLoader.load, take 567, 636 and 887 ms (warm page cache, the same load). In the step KitLoad reads them on its worker threads, beside the other stages, so the step rises by at most that, under 1 s. A cold disk read of the about 150 MB is not measured.

## Decisions and evidence

Seen 2026-12-17 in the laptop log: KitLoad warnings for field_night, wind_bare, stream, bird_field_1, bird_field_2, forest, hills read after Loading ended. The same run: models stage 69.0 s (PERF.127, PERF.131 evidence).
- Decided by the user, 2026-12-17: "Laptop has 32Gb, throw in more preloads, i guess." RAM may be traded for preloading on both machines (the laptop run used 6.6 GB RSS; storage/perf/laptop-run-2026-12-17-2123.md). Related: PERF.149, PERF.150.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Loud arch evidence recorded under Validation: sound read-after-Loading lines 9 on main, 0 on the branch. Left: the laptop run (deep check); the cold-disk cost of the added 150 MB.
Commit: records/laptop-run-1217
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: none (record only)
Validation: none yet
Next action: Find where the Loading list is built (kit_load.gd) and add the sound rows.
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
