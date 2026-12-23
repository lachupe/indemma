---
id: "FIX.1579"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "FIX.1579 1600 ladder and fence arch"
verification: {"scenario": "stairs_smoke passes with every rope ladder in a room that names a tree measured against the trunk"}
topic_plan: "self"
fast_check: "stairs_smoke"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer (fresh agent)", "model": "opus", "day": "2026-12-23", "sha": "c17f8a416218", "verdict": "land", "check": ["stairs_smoke"], "source": "reviewer agent's report in session fix-1579-1600-43ced8, 2026-12-23; its condition, a green stairs_smoke at this SHA, met by the landing gate", "topic": {}, "recorded_by": "5c706dba-8892-4335-afe1-17812ce98dea"}
implementers: ["5c706dba-8892-4335-afe1-17812ce98dea", "FIX.1579 1600 ladder and fence arch"]
stage: "handed-over"
branch: "fix/1579-ladder-tree-1223@c17f8a416218b23196a5b654f1b41745f99f5a3c"
worktree: "fix-1579-1600-43ced8"
stage_note: "PLEASE LAND sent"
assignment: {"session": "5c706dba-8892-4335-afe1-17812ce98dea", "name": "FIX.1579 1600 ladder and fence arch", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1579-1600-43ced8", "branch": "fix/1579-ladder-tree-1223@c17f8a416218b23196a5b654f1b41745f99f5a3c", "started": "2026-12-23T20:48:11Z"}
---

# FIX.1579 — Rope ladder up in Golden Wood room 21570 runs into a tree (stairs_smoke red on main)
## Goal and scope

Request: from the full suite red on main 2026-12-23 (board 398f74604f84): "Room 21570 (Golden Wood) rope_ladder up ... into the prop tree".
Outcome: the stairs check judges a way up beside a tree by the tree's trunk, as the game does; no change to the map or the client.
Depends on: none
Constraints: ADR 0506 (ways up and down); principle 2 (tests guard rules, not map state)

Fact and owner: what a standing tree blocks, `TreeStand.solid_of`; no new fact

## Acceptance

- `stairs_smoke` passes on the current map with 21570's ladder measured, and no room is excepted by its number.
- Every rope or rope ladder up in a room that names a tree is measured, and each one is clear of the trunk.
- A way that stands in a tree's trunk still fails the check.

## Validation

Fast and deep: `stairs_smoke` (its made-up tree and the map's own rope ladders).

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Red on main 2026-12-23

Test: tests/stairs_smoke.gd. Main c63e3ed04 (source A: full suite, rented machine, session c330392c, board 398f74604f84) and main 0206afb274 (source B: map tier, arch, coordinator). Failing line: 'Room 21570 (Golden Wood) rope_ladder up FOREST: walls inf props 0.00 spots 6.33 top 4.50 bottom 0.00 into the prop tree'. In game terms: the rope ladder going up in room 21570 runs into a tree. Related: FIX.383 (stairs_smoke pins; says none left).

## Cause and change 2026-12-23

By the words the ladder belongs on that tree: 21570 'a thin rope ladder can be seen, its colours merging with the grey bark of the tree', and 21951 above it 'The only entrance into this home is the rope ladder leading up the trunk of the great tree'. The check was wrong: it took the tree by the box of its whole crown, which reaches the room's corner. Change (test only): stairs_smoke takes a tree by TreeStand.solid_of(), as the game does, measures every rope or rope ladder up in a room that names a tree, and a made-up tree shows a way in the trunk still fails. Left as it is: the ladder hangs at its usual place in the room's corner, some units from the trunk, not on it.

## Independent review 2026-12-23 · c17f8a416218 · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- model: opus
- day: 2026-12-23
- sha: c17f8a416218
- verdict: land
- check: stairs_smoke
- source: reviewer agent's report in session fix-1579-1600-43ced8, 2026-12-23; its condition, a green stairs_smoke at this SHA, met by the landing gate
- recorded_by: 5c706dba-8892-4335-afe1-17812ce98dea

## Result 2026-12-23

stairs_smoke green at c17f8a416218b23196a5b654f1b41745f99f5a3c in the landing gate on the test machine, not cached. Nine rope ladders go up in rooms that name a tree and all are clear of the trunk: 111170, 112240, 113466, 17149, 21570, 21890, 21894, 21920, 2734.
