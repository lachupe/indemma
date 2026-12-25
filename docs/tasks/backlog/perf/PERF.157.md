---
id: "PERF.157"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "a laptop run with containers and a corpse logs no features.container_view long frame and no 'drawn but not held' line"}
topic_plan: "self"
fast_check: "warm kinds census test"
deep_check: "laptop tour through the screenshots session"
implementers: ["174c063e-383c-400e-b8fe-65f24f85a6a7", "Laptop performance and shader tracks"]
landed: "4adea6f1db3d 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.157 — Room contents view: a 30 s main-thread wait stopped the game; its fade-ring materials miss shader warm-up
## Goal and scope

Request: the user, 2026-12-20: "lagged and got killed, check last run" (laptop play 11:25 to 12:09, log
indemma-2026-12-20-112529-1446487.log in the game's user logs).
Outcome: the room-contents view (src/runtime/features/container_view.gd: container stand-ins, corpses, fade rings) never
holds the main thread waiting, and every material it draws is in the shader warm-up.
Evidence from the run:
- 12:09:29 the watchdog stopped the game: frame 43890 ran 30.0 s with only `features.container_view` open (29.8 s); the
  main thread slept on futex_do_wait (a lock or another thread) and ran 0.2 s of the 30 s. No nested FrameBudget scope
  was open (no kit.load), so the wait is in container_view's own code or in an engine call it makes.
- 12:08:23 "Shader warm-up: drawn but not held: std:StandardMaterial3D|1|1|2|..." and 8 s later frame 43539: 7.3 s, of
  it features.container_view 3.7 s, blocked 5.5 s. 9 such misses in the run (11:40, 11:43, 11:45, 11:47, 12:08); the
  transparent, unshaded ones match the fade rings that fade() recolours (ring.material_override StandardMaterial3D).
- Memory pressure made every wait longer: another session ran six headless test Godots (9 GB RSS cap each) on the
  laptop during play; 104 of 161 long frames waited on the disk (folio_wait_bit_common); swap 17 of 29 GB. The
  start-up warm-up took 302.9 s for 320 pipelines (947 ms each).
Depends on: PERF.18 (warm kinds census).
Constraints: ADR on shader warm-up kinds (owners declare `warm_drawn()`); AGENTS.md principle 1 (find the waiting call,
remove its class at the source, no timeout or retry).

## Acceptance

- Find which call in container_view waits on a lock (reproduce with a Tracy capture or the frame probe on the test
  machine with a corpse and an opened container in the room) and remove the wait from the main thread.
- ContainerView declares its stand-in, corpse and ring materials through `warm_drawn()`; a play run that opens
  containers and leaves a corpse logs 0 "drawn but not held" lines from it.

## Validation

Census: tools/warm_kinds.sh lists the container view's kinds; a laptop run with containers shows no
features.container_view long frame over the budget and no "drawn but not held" line.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
