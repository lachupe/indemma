---
id: "PERF.309"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Online, quiet, in frames of 45 ms, filler, exit lines, land jobs and cave formations finish their waiting work"}
topic_plan: "self"
fast_check: "one slow-frame case per drawer, red before"
deep_check: "the laptop session of PERF.308"
---

# PERF.309 — Four late drawers of scenery wait for spare time and never claim a turn
## Goal and scope

Request: found by the independent review of PERF.308, 2026-12-29 (finding 2). The user on PERF.308: "Buildings and roads did not even load
up properly"; "let the whole rest budget go into filling the scene".
Outcome: in quiet online play each of these four also gets its turn, however slow the frame. Not here: the scheduler itself (PERF.308).
Depends on: PERF.308 (`PlayPacing.least_turn`, `StreamTurns.offer(..., least)`).
Constraints: ADR 0601 point 6, ADR 0463 (commands and text first; fights, enemies, traffic and backlog keep their small allowances).

They ask `FrameBudget.yield_scenery()` and do nothing when it says yes, without queueing for a turn. Online, once a frame has used its
time before they ask (about 31 ms after PERF.308), they get nothing for as long as frames stay that slow:
- `src/runtime/world/map_filler.gd:86`: posed rooms taken up, near filler asked for.
- `src/runtime/world/exit_lines.gd:138`: the exit lines after a change.
- `src/runtime/world/world_terrain.gd:308` and `:328`: finished land jobs taken up, the land mask prepared.
- `src/runtime/world/cave_formation_draw.gd:20` and `:47`: finished cave formations taken up, near ones asked for.

`MapWindow.scene_waiting()` does not count their waiting work either, so it does not bring the 33 ms frame by itself.

Fact and owner: `frame.stream_slice`, `src/runtime/core/frame_budget.gd:stream_slice`

## Acceptance

- Online, quiet, in frames of 45 ms: each of the four finishes its waiting work.
- None of them claims a turn while it has nothing to do, nor in a fight, with an enemy, on typing or on a backlog.

## Validation

Fast: one case per drawer in frames of 45 ms, as `check_slow_frames` in room_ladder_smoke does it, red before.
Deep: the laptop session of PERF.308.

## Decisions and evidence

By code reading only: no log shows one of these four waiting. Review: `<storage>/topics/laptop-1228/slow-build-1229/review-PERF.308.md`.

## Handoff / resume

Updated: 2026-12-29
Implemented: nothing yet
Validation: none
Next action: after PERF.308 has landed, give each of the four a claimed turn
Blockers / unverified: whether any of them is starved in real play

## Queued 2026-12-30

The user handed this to the session Optimize (branch of PERF.307) on 2026-12-30 as the next work after PERF.308, and said it can wait until someone sees it happen. It comes after PERF.307; not picked up yet, nothing built. Still found by code reading only. Re-checked on PERF.307's branch: the four still ask yield_scenery() and claim no turn (map_filler.gd:87, exit_lines.gd:138, world_terrain.gd:305 and :325, cave_formation_draw.gd:20 and :47).

## Depends on PERF.311

Claimed turns only help in quiet play, which today is about 2 % of the laptop's online rows (PERF.311: quiet play counts as unknown before the first fight and in empty rooms). Do PERF.311 first.
