---
id: "FIX.1449"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"scenario": "A reading's place that names a wall answers walls"}
topic_plan: "self"
fast_check: "a test of place_of()"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "independent reviewer", "day": "2026-12-24", "sha": "9f4715bdd046", "verdict": "land", "check": ["prop_place_walls_smoke"], "source": "storage/topics/bugfixing-1223/review-edit2.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "mume-9f"]
stage: "handed-over"
branch: "fix/1449-things-on-walls-b-1224@9f4715bdd046fda18b7578cf6c955312c0422bf2"
worktree: "mume3d-bf-edit"
stage_note: "Runtime code only, no bake. The gate on the rented machine is red at warm_kinds_smoke only, and that is red with the same words on the branch's base 4dcbcb31f4 without the fix (probe/base-1449-1224). The user said yes to the look."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-edit", "branch": "fix/1449-things-on-walls-b-1224@9f4715bdd046fda18b7578cf6c955312c0422bf2", "started": "2026-12-24T02:33:11Z"}
---

# FIX.1449 — A reading's place that names a wall is not read as along the walls (196 readings, 14 sets lose their piece numbers)
## Goal and scope

Request: none from the user; the review of FIX.1389 (stabilize-1221/REVIEW-13.md), 2026-12-22.
Outcome: A stored reading's place that names a wall is read as along the walls; the 14 sets keep their piece numbers. Places that name no wall do not change.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: found with tools/facts.py who src/runtime/rooms/prop_arrangement.gd

## Acceptance

- The readings whose place names a wall answer 'walls' (census before and after, 196 pairs).
- No reading that names no wall changes its answer.
- The 14 sets keep their piece numbers.

## Validation

- A smoke or Python test on place_of() with the words of the census.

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

## Found 2026-12-22 (Big Stabilization)

From the review of FIX.1389 (stabilize-1221/REVIEW-13.md): place_of() reads a stored reading's 'where' without knowing a wall word as 'walls'. 196 room and thing pairs; in 14 sets a lost piece number.

## Note 2026-12-23

Scope after review (2026-12-23): 211 pairs in 210 rooms change, all from no place to walls (276 to 487 places). Of the 14 sets 11590, 102815, 38135 and 93833 now stand along the walls; 102811 and 37454 already did. 1704, 11560, 17292, 5100, 113517, 115430, 119394 and 13349 do not change: their stored place names no wall as a whole, so this rule does not reach them. One wrong new reading: 118160 'outside the barn walls', an open field without a set.

## Note 2026-12-24

House kit, 2026-12-24 (55d8243e5fdd): no conflict, land any time.

## Note 2026-12-24

Pictures before/after viewed 2026-12-24: torches hang along the walls (38135, 11590), shelves and stands along walls. The dark box new in 38135 seen from above is most likely the room's bench (text: benches and tables; room record: bench drawn), standing where the single torch hung before. Waits for the user's look.

## Note 2026-12-24

The user, 2026-12-24, asked with the before/after pictures whether it may land: "Yes, land it!" Branch fix/1449-things-on-walls-1224 @ aaabd0c6a09fd74b58772cbad6b077f35a4e9054, the reviewed code as one commit on main; gate on the rented machine.

## Independent review 2026-12-24 · 9f4715bdd046 · independent reviewer

- reviewer: independent reviewer
- day: 2026-12-24
- sha: 9f4715bdd046
- verdict: land
- check: prop_place_walls_smoke
- source: storage/topics/bugfixing-1223/review-edit2.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
