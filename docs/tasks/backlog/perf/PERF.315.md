---
id: "PERF.315"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.315 — The surroundings of a town or cave vanish and are made whole again when a way out comes into sight
## Goal and scope

Request: found by the Performance session on 2026-12-31 while tracing the graphics card reads (PERF.314); the user's order of 2026-12-30
was to "pick the most important and work on them one by one".
Outcome: walking through a town or cave, the rock and land round it stay drawn when a way out comes into or goes out of sight.
Constraints: runtime only, no bake; made on a worker as before (docs/current/world-streaming.md, "The instance surround").

## Acceptance

- With only the ways out in sight changed, what is drawn stands until the new mesh is ready.
- The land of a place is made once for a storey, not once for every set of ways.
- Other rooms known, another storey or another place still leave nothing of the old one standing.

## Validation

Fast: `instance_surround_smoke` (check_ways_in_sight), `land_holes_smoke` (check_land_kept). Walk with the parts timed, before and after:
storage/topics/surround-1231. A look on the laptop in Fornost and Moria.

## Handoff / resume

Updated: 2026-12-31 CET
Commit: perf/315-surround-ways-1231
Next action: tests, the timed walk, review, landing gate.
Blockers / unverified: whether the laptop shows the gap today has not been seen, only read from the code.

## Note 2026-12-31

2026-12-31, found on a walk through Bree, Fornost and Moria (probe/surround-parts-1231 e83b109bbc on dd87acf460, headless on the rented machine). InstanceSurround.key_of() holds the ways out in sight. Every new set of them cleared what was drawn at once and had the whole place made again on a worker: Fornost 0.37 s, Bree 1.0 s, Moria 1.8 s, of it the land 0.26, 0.6 and 1.4 to 1.6 s. The land is the same for every set: FrameLand.floors_of() leaves the way tiles out. In that walk Fornost's main storey had at least nine such sets. The headless run does this in the frame; the game with a window does it on a worker, so the player sees no freeze but, by reading the code, no rock and land round the place until it is ready. Not seen on the laptop yet. Its own step.surround frames of 2026-12-27 were at most 68 ms. Fix on perf/315-surround-ways-1231: what is drawn stands until the new one is there, one job at a time, and the land already made is used again.

## Note 2026-12-31

Handed over: perf/315-surround-ways-1231 @ 82fa39f5ae, gate passed (16 smokes, 12 python modules). The surroundings drawn stand until the new ones are ready; the land inside the place is reused; only the way tiles are worked out again, unless the rooms in sight changed too (Discovery). Same walk on the rented machine, one change of ways: worker time Bree 1.26 s to 0.29 s, Fornost 0.37 to 0.11 s, Moria about 1.7 to 0.37 s; main thread Bree 28 ms to 0.3 ms, Fornost 10 to at most 0.4 ms, Moria 35 to 0.3 ms. The shortcut gave the same holes and cache string as a full gathering 23 of 23 times (measured at 0aeed9be17, before the sight check was added). Left: seen on the laptop in Fornost and Moria; only one entry room is prepared per storey; two overlapping jobs may both make the land.
