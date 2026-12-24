---
id: "FIX.1636"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"measurement": "No carve or model load on the main thread in the named paths"}
topic_plan: "self"
fast_check: "bridge_arch_smoke, plan_job_smoke"
deep_check: "timed jump to 5110 with a cold cache"
review: {"reviewer": "fresh Opus reviewer, 24 Dec", "day": "2026-12-24", "sha": "e032e8cb92b3", "verdict": "land", "check": ["architecture_smoke"], "source": "storage/topics/bugfixing-1223/review-1636.md; judged f712432fdc, then two lines: Threads.main() for the thread id, the smoke's public ladder step", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet fixer, Bug fix tickets"]
stage: "handed-over"
branch: "fix/1636-deck-plan-off-main-1224@e032e8cb92b34dac3a83b12dcaf95ad6971be2db"
worktree: "mume3d-bf-1636"
stage_note: "Review LAND, 5 of 5 smokes, landing gate passed, no bake."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1636", "branch": "fix/1636-deck-plan-off-main-1224@e032e8cb92b34dac3a83b12dcaf95ad6971be2db", "started": "2026-12-24T19:24:28Z"}
---

# FIX.1636 — A room finished at once plans its bridge deck on the main thread

## Goal and scope

FIX.1325 carves the ramp of room 5110's bridge on a worker (`src/runtime/rooms/deck_job.gd`). Where a room is finished at
once, before its plans are done, the first carve of a shape still runs on the main thread: about 90-127 ms, once per shape and
session. Paths named by its review, by reading, none seen in live jumps: `map_window.gd:116` (door dressed while the kept room
behind it is planning), `:1312` (cached frame shown before its plan is laid), `:1705` (`create_room`), `resting_pool.gd:72`,
`finish_all` at `room_ladder.gd:180` and `reach_preload.gd:389`. A bridge model not loaded ahead costs 10-20 ms in
`deck_job.gd:39` and `:59`. These are general paths of RoomPlans, not the ramp's own.

## Acceptance

- A measured run through each named path that a player can reach shows no carve and no model load on the main thread.
- Paths no player can reach are named in the record with the reason.

## Validation

Focused check: bridge_arch_smoke and plan_job_smoke; a timed jump to 5110 with a cold cache.

## Decisions and evidence

Review: `storage/topics/bugfixing-1223/review-1325-c.md` items 3 and 4 (2026-12-24). Waits for FIX.1325 to land.

## Note 2026-12-24

The model load (10-20 ms, once per model) is split off to PERF.217; this ticket is the carve.

## Note 2026-12-24

Paths no player can reach: RoomLadder.settle(), finish_all(), settle_now, build_all_pending and settle_reach_now have no caller in src, only tests call them. Reachable and now free of a carve on the main thread: hidden_view, the cached frame shown again, the stall wake, a rebuilt room (0 carves there; 121-276 ms with the guards taken out, 2.5 ms for the rebuilt room). Left with PERF.217: the model's first load, and a deck planned with a stand-in model that is then swapped, which the props stage would still carve on the main thread.

## Independent review 2026-12-24 · e032e8cb92b3 · fresh Opus reviewer, 24 Dec

- reviewer: fresh Opus reviewer, 24 Dec
- day: 2026-12-24
- sha: e032e8cb92b3
- verdict: land
- check: architecture_smoke
- source: storage/topics/bugfixing-1223/review-1636.md; judged f712432fdc, then two lines: Threads.main() for the thread id, the smoke's public ladder step
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
