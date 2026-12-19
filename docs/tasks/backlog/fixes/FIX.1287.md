---
id: "FIX.1287"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "stairs_smoke with the map passes on main"}
topic_plan: "self"
fast_check: "tools/quick_gate.sh stairs_smoke on the test machine"
deep_check: "a picture of 113385 down its stair"
implementers: ["2f38e15c-1f93-4e48-81cd-b178ea3db05b"]
stage: "fixing"
branch: "claude/fix-1287-perf-146-4be020"
assignment: {"session": "2f38e15c-1f93-4e48-81cd-b178ea3db05b", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T17:36:13Z"}
---

# FIX.1287 — stairs_smoke red on main: room 113385's winding stair down runs into the prop stone_blocks and looks into the void
## Goal and scope

Request: found by the worker of FIX.1225/FIX.1230 on 2026-12-19 while running stairs_smoke on the test machine (its branch does not touch ways' geometry); the user's standing rule that main stays green (AGENTS.md principle 3: findings become tickets).
Outcome: stairs_smoke fails on main with one map check: "Room 113385 (At the Top of Spiral Stairs) winding down TUNNEL: walls inf props 0.00 spots 1.79 top -0.00 bottom -4.57 into the prop stone_blocks, 1 looks into the void from the hole". Find why the way down's well in 113385 meets the prop stone_blocks and shows the void, and fix the cause (the class FIX.613 closed: a way down under a stair model must not look into nothing).
Depends on: none. Related: FIX.613 (done; the same "looks into the void from the hole" class), MAPEDIT.252/253 (113385's hand place in the instance frame).
Constraints: AGENTS.md principle 1 (fix the class), principle 2 (the check is a rule, not map state: do not relax it).

Fact and owner: unknown; run `tools/facts.py who` on the way-down well (RoomWaysBuilder Mesher.lining) and on the prop placement before deciding.

## Acceptance

- stairs_smoke with the map passes: no way down looks into the void, 113385 included.
- The cause is named (the well's lining, the prop placement over a way's hole, or the instance layout) and fixed at its source.

## Validation

Fast: tests/stairs_smoke.gd with --map. Deep: a picture of 113385 looking down its stair.

## Decisions and evidence

- Same failing line in five gate runs on the test machine on 2026-12-19 (08:25, 15:28, 15:53, 16:57, 17:02; <storage>/tmp/indemma-gate-*/tests/stairs_smoke.log), the first before the reporting branch existed: it is on main, not a branch's.
- Priority P1: it turns every gate that runs stairs_smoke red (landing gates included).

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: record only
Implemented: nothing
Validation: none
Next action: reproduce with stairs_smoke --map on the test machine; read 113385's way down and the stone_blocks prop placement.
Blockers / unverified: whether the last landing or the map/world data brought it
