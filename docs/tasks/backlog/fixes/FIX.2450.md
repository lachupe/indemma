---
id: "FIX.2450"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The four map tests pass on main's bake or their cause is named"}
topic_plan: "self"
fast_check: "way_object_rows_smoke tower_found_doors_smoke hidden_way_other_room_smoke dwarven_hall_smoke"
deep_check: "landing gate"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "4583d5d1cb5d", "verdict": "land", "check": ["hidden_way_other_room_smoke", "way_object_rows_smoke", "tower_found_doors_smoke", "dwarven_hall_smoke"], "source": "<storage>/topics/bugfixing-1230/review-328.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/bugs-client-1231"
worktree: "mume3d-bf-words"
stage_note: "In the client bundle fix/bugs-client-1231 @ 2e3b7bc507, tests green, reviewed LAND; waits for the landing."
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-words", "branch": "fix/bugs-client-1231", "started": "2026-12-31T03:40:00Z"}
---

# FIX.2450 — Four map tests red on main after the bake of 30 Dec: a way face without an owner (101335 south), walls round a tower's doorways, two hidden ways with a bare doorway (119251 east, 17342 south), fruit on the jewel tree
## Goal and scope

Request: found by House kit on main dd87acf460, 31 Dec 2026 (see the note below); not a player's report.
Outcome: each of the four red tests names a real fault that is cured by its rule, or is itself wrong and corrected with the reason.
Depends on: FIX.2143 (hidden ways 119251 east, 17342 south).
Constraints: hidden ways stay hidden until found; no check is loosened to turn green; a cure in bake code goes on a branch of its own.

## Acceptance

- way_object_rows_smoke: every face of 101335 south|104099 north has its owner.
- tower_found_doors_smoke: the three doorways named in the note stand in a wall, or the rule is shown not to apply to them.
- hidden_way_other_room_smoke: 119251 east and 17342 south leave no bare doorway while open and not yet found.
- dwarven_hall_smoke: no fruit hangs on the jewel tree.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Note 2026-12-31

Found by House kit 31 Dec on main dd87acf460 (scratch/hk-main-base-1231, rented; log <storage>/jobs/hk-main-base.log). way_object_rows_smoke: 101335:south|104099:north has no owner for one face. tower_found_doors_smoke: no wall round three doorways (0,-1,-7.75), (0,4.2,-7.75), (-5,2,-7.75); the rule is from 0f29944580. hidden_way_other_room_smoke: 119251 east and 17342 south, two of the five ways FIX.2143 changed (8c79174a27), so look there first. dwarven_hall_smoke: fruit on bmh_stone_jewel_tree. buildings_smoke is FIX.2031 and FIX.2413, not here.

## Independent review 2026-12-31 · 4583d5d1cb5d · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 4583d5d1cb5d
- verdict: land
- check: hidden_way_other_room_smoke, way_object_rows_smoke, tower_found_doors_smoke, dwarven_hall_smoke
- source: <storage>/topics/bugfixing-1230/review-328.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
