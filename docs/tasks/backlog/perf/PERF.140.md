---
id: "PERF.140"
kind: "perf"
status: "superseded"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The study tour accounts for the ladder's own 3.4 s (3.99 s cold) in named scopes: facts, steps, exit markers, ways piece, door leaves, make_view; RoomPhases times at least one room per leg", "scenario": "The probe prints the split and the unscoped remainder is under 10 % of it"}
fast_check: "Smoke: a frame that builds a room reports each ladder scope name"
deep_check: "The study probe warm and cold; owners table before and after; update the study table"
topic_plan: "docs/plan/loading-track.md"
closed: "2026-12-18"
---

# PERF.140 — Measure the room build ladder's unmeasured time with timing scopes
## Goal and scope

Request: the user, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?" and the standing goal "I want everything to be loaded before we actually let player in"; then, on the study's list: "File all as tickets, go one by one, though start with the minimap!" (the minimap ticket is filed separately; this ticket is the next one on the list, one by one). Plan and earlier words: [the loading plan](../../../plan/loading-track.md). Study: indemma-knowledge `studies/loading-1216/runtime-built.md` (raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour: halls from room 1, relocation to Bree 117089, relocation to forest 6321; Full preset, Forward+, test machine under a running bake, so main-thread times are a loaded desktop's and the laptop is 2-3 times slower).
Outcome: The ladder's own time (`fill.ladder`, `fill.ahead`, `body_room`: 3,386 ms warm, 3,991 ms cold per tour) is one unscoped block. Add timing scopes to its parts (room facts, steps, exit markers, the ways piece, door leaves, `MapWindow.make_view`) and fix the probe's RoomPhases hookup, so the family splits into measured pieces and the other tickets of this list choose what moves with numbers. No behaviour changes.
Depends on: None. Needed before PERF.36's next family and before PERF.141's arrival hold is sized.
Constraints: FrameBudget scopes only (names the existing `owners` and `noted` read); ADR 0404; no comments in code; no test asserts a time. The scopes ship in the game as the others do and cost nothing when the budget is off.

Fact and owner: who times the ladder: `RoomLadder`, `MapWindow.make_view`, `MapRoomView.build_next_piece`, `RoomSides`, `RoomDoors`, `RoomExits`, `WayObject.hang_all`, `RoomWindows`, `SoilSkirt`, `RoomTown`; the scope names are owned by FrameBudget. No facts row; none needed.

## Acceptance

- Rerun of the study's tour: the probe's per-leg owners table shows the ladder's 3,386 ms (warm) split into named scopes (facts, steps, exit markers, ways piece, door leaves, make_view, tail) whose sum with the remaining unscoped own time equals it, and the unscoped remainder is under 10 % of it.
- The probe's RoomPhases hookup works: `MapWindow.room_phases` is set, `begin()` runs on it, and the census reports at least one timed room per leg (today 0 timed in all three legs; cause not looked into: `make_view` reads it, yet `begin()` never ran on it).
- The ladder bookkeeping (2,560 ms: `fill`, `fill.warm`, `fill.retire`, `reach`, `far.rooms`) keeps its scopes; the shell family (1,311 ms scoped) is not double counted.
- The result is written back to the study as a table with the split per leg (halls 84, Bree 950, forest 2,352 ms ladder own time today) and the ticket names the three largest pieces for PERF.36 and PERF.141.
- Failure case to show: a forest relocation where the unmeasured 4.5 s of a 41 s leg was the study's gap: it now shows which scope holds it.

## Validation

- Fast: a smoke that the scopes exist (a frame that builds a room reports each scope name in `noted`; counts and names, not times).
- Deep: the study's probe `rb.gd` warm and cold, owners table before and after; update the study's table in indemma-knowledge.

## Decisions and evidence

- 2026-12-17 (the Performance session, FEAT.664): folded into FEAT.664 as slice 3 (its first measurement), the same work under ADR 0428 (rooms as baked chunks); continue there.

- Study recommended order step 3: "Scope the ladder's own time ... and fix the probe's RoomPhases hookup, so row 1 splits into measured pieces. Size: half a day. Needed before choosing what moves."
- Priority P2: a measuring ticket that unblocks the others rather than serving the goal's path by itself (indemma-prioritize rule 3); move to P1 if PERF.141's design waits on it.
- Related: PERF.36 (slice 6c numbers: side decisions 1.66 ms a room, 0.23 code meshes a room), PERF.141.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: ticket only (records/runtime-built-1217)
Implemented: nothing yet
Validation: none
Next action: add the scopes; find why `begin()` never ran on the probe's RoomPhases
Blockers / unverified: none
