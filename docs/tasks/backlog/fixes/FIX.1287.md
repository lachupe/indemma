---
id: "FIX.1287"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "stairs_smoke with the map passes on main"}
topic_plan: "self"
fast_check: "tools/quick_gate.sh stairs_smoke on the test machine"
deep_check: "a picture of 113385 down its stair"
landed: "db056fd043 2026-12-19"
implementers: ["2f38e15c-1f93-4e48-81cd-b178ea3db05b"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["stairs_smoke"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "db056fd043 2026-12-19", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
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

- 2026-12-19 evening (worker, Opus): covered by the coordinator's post-bake fix, landed on main with its release bake: e1f26f356f
  ("cobweb and stone_blocks footprints cover their wired models", stone_blocks footprint 1.1 -> 1.9) and db056fd043 (1.9 -> 3.0, to
  cover single_wagon_stones' 2.97 m reach), merged in land/bake1219-1300 (dba7337103) and baked in 6251118d2c. The cause: data/props/rules.json
  gave stone_blocks a footprint smaller than its wired models, so the prop's keep-clear held less than the model stood on and the model
  reached over 113385's way-down well. The fix is at the source: the footprint the placer keeps clear covers the model (one owner,
  rules.json footprint). Proof: tools/quick_gate.sh stairs_smoke on main's world (bbf69c3a8e plus a bake-tool-only branch,
  claude/fix-1287-perf-146-4be020), on the laptop by the user's word of 2026-12-19: "stairs_smoke 0 255s", "tests: 1 of 1 passed",
  "PASSED in 399 s"; its log names 113385 nowhere. Not re-checked: a picture of 113385 down its stair (the deep check).

## Handoff / resume

Updated: 2026-12-19 (CET)
Commit: none of its own; covered by e1f26f356f and db056fd043 (on main)
Implemented: nothing here; stairs_smoke proved green on main's world
Validation: tools/quick_gate.sh stairs_smoke PASSED (laptop, 2026-12-19)
Next action: none; a picture of 113385 is optional
Blockers / unverified: the picture

## Audit 2026-12-20

Recorded verified ancestor `db056fd043` (`stone_blocks` footprint 3.0) and staged `live` for test proof/review.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: stairs_smoke
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
