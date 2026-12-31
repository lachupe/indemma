---
id: "FIX.2418"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The steps from 5424 up to 5400 show through 5424's east doorway once found; unfound nothing gives the way away"}
topic_plan: "self"
fast_check: "a test on the cave shell's floor over a stair's run"
deep_check: "pictures of 5424 east and 5400 west"
landed: "7c87b8988368 2026-12-31"
landed_work: "e4ae573414b2"
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "Mapedit and map fixes", "mume-7c"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["hidden_flight_smoke", "test_cave_shell_ways.py"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "7c87b8988368 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2418 — Rock of the cave passage 5400 hides most of the steps behind 5424's east door
## Goal and scope

Request: found while checking FIX.2240 on 2026-12-30: with the secret found and the door open, rock of cave room 5400 fills 5424's east doorway and hides most of the steps up to 5400.
Outcome: the ground of 5400's hidden way down (its patch in the cave shell) lies under the treads of the stair the game lays there and still meets both rooms' floors. The stair, the stair models' bed and the walls do not change.
Depends on: FIX.2240 for the doorway itself (on main a dark panel still covers it); a bake of the cave shell.
Constraints: one owner per fact; nothing of the way shows before it is found; no rule for a single room.

Fact and owner: way.model_bed (ground_way_builder.gd MODEL_BED) and way.tread_rise (ground_way_builder.gd STEP_RISE), both new rows, both read by bake/cave_shell/mesh.py passage_ground()

## Acceptance

- With the secret found and the door open, the steps from 5424 up to 5400 show through 5424's east doorway, as they do at 109560 north.
- With the secret not found, nothing in 5424 gives the way away.

## Validation

- `tests/test_cave_shell_ways.py` HiddenFlight: the ground lies under the treads of the laid stair (heights kept in `tests/fixtures/hidden_flight.json`) and under plain steps, meets both floors, takes the game's own bed and rise; unfound, the shell of the upper room is the same to the byte.
- `tests/hidden_flight_smoke.gd` (map tier): the stair drawn on 5424's hidden way up on the real map is way_rock_cut_steps with the kept tread heights.
- Still to do after the bake: pictures of 5424 east and 5400 west with the way found, and 5424 east with it not found.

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

## Note 2026-12-30

Found with FIX.2240 (2026-12-30): with the secret found and the door open, the baked cave shell floor of 5400 lies over most of the treads, so from 5424 an orange rock ramp fills the doorway and only the stair's two side strips show. Picture: storage/topics/mapfix-1230/shots-2240-round2/f5424-east.png. Before FIX.2240 a dark panel hid it. Expected: the steps show through the doorway. 109560 north up to 109557 has the same make-up; its picture is in shots-2240-round3. Cause is in the cave shell bake, not in the stair code.

## Note 2026-12-30

Correction (pictures shots-2240-round3, f109560-north): 109560 north shows its steps well, so only 5424|5400 is bad. Start with the difference between the two.

## Note 2026-12-30

Review of c8f2608cad: FIX FIRST. The game lays the model way_rock_cut_steps there, sunk 0.25 at its foot, not steps(); with the 0.18 drop 55-65% of its treads stay buried (100% today). Builder resumed: depth from the model's own facts, test on the real stair. review-2418.md

## Independent review 2026-12-30 · 9984e2527b2f · a06d3d8da8daca467

- reviewer: a06d3d8da8daca467
- model: opus
- day: 2026-12-30
- sha: 9984e2527b2f
- verdict: land
- check: hidden_flight_smoke
- source: <storage>/topics/mapfix-1230/review-2418.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: hidden_flight_smoke, test_cave_shell_ways.py
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
