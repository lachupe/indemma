---
id: "FIX.1636"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "No carve or model load on the main thread in the named paths"}
topic_plan: "self"
fast_check: "bridge_arch_smoke, plan_job_smoke"
deep_check: "timed jump to 5110 with a cold cache"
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
