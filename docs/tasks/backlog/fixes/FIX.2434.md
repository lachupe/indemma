---
id: "FIX.2434"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
requests: ["032d528dd1c44a8629738e4467224f91"]
verification: {"scenario": "In 8137 no sky shows above the arch east"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "ea87550717", "verdict": "land", "check": ["seam_slot_smoke"], "source": "<storage>/topics/bugfixing-1230/review-337.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-bc"]
stage: "handed-over"
branch: "fix/bugs-client-b-1231"
worktree: "mume3d-bf-2426"
stage_note: "Handed over in fix/bugs-client-b-1231 @ b5a4bc435e, no bake; gate passed 10 of 10; review 337 LAND"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2426", "branch": "fix/bugs-client-b-1231", "started": "2026-12-31T05:25:47Z"}
---

# FIX.2434 — Handsome Cavern: a strip of sky shows through the rock above the arch east
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> tearing up there

Room 8137 (Handsome Cavern), request 032d528dd1c44a8629738e4467224f91, picture `<keep>/finds/request-pictures/032d528dd1c44a8629738e4467224f91.webp`, camera `{"fov_degrees": 72, "heading_degrees": 92.7, "looking_down_degrees": -25.2, "position": [6765, 1.55, 512]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- In 8137, looking up in every direction in first person, no sky shows except through a real opening.
- The check covers cave rooms next to an opening to the open, not this room alone.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture, looking up in first person to the east, shows a thin bright blue line between the rock above the carved arch and the wall behind it: the sky seen through a slit.
- Near it, not the same: FIX.1997 (underground rooms beside open land show a sky mixed with rock, in progress). Other work on this cavern is running (FEAT.897); agree on the files first.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Independent review 2026-12-31 · ea87550717 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: ea87550717
- verdict: land
- check: seam_slot_smoke
- source: <storage>/topics/bugfixing-1230/review-337.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
