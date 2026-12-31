---
id: "FIX.2436"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
requests: ["513cf17fa4141b9c23927a655da790b3"]
verification: {"scenario": "From 8206 the small camp is open and reads as a camp"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "ea87550717", "verdict": "land", "check": ["miniature_outside_smoke"], "source": "<storage>/topics/bugfixing-1230/review-337.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-bc"]
stage: "handed-over"
branch: "fix/bugs-client-b-1231"
worktree: "mume3d-bf-2426"
stage_note: "Handed over in fix/bugs-client-b-1231 @ b5a4bc435e, no bake; gate passed 10 of 10; review 337 LAND"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2426", "branch": "fix/bugs-client-b-1231", "started": "2026-12-31T05:25:50Z"}
---

# FIX.2436 — Misty Mountains: the small camp by the Source of the River is a solid block covered in dark rock
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> the camp is somehow full solid, covered in something

Room 8206 (Trail through the Mountains), request 513cf17fa4141b9c23927a655da790b3, picture `<keep>/finds/request-pictures/513cf17fa4141b9c23927a655da790b3.webp`, camera `{"fov_degrees": 72, "heading_degrees": 166.2, "looking_down_degrees": -8.1, "position": [6736, 127.21, 275]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- Seen from 8206 and 8211 the camp reads as a camp: open, with nothing solid filling or covering it.
- If the cause is a rule (a roof, a rock cover or a lid put on an open camp), it is cured for every camp.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture, first person from 8206 looking south-south-east, shows a large closed block with sloped sides of dark rock, a pale rim and a black flat top, where the camp should be.
- The camp meant is probably room 8236: 8211 (south of 8206) says "to the east you spy a small camp", and its exit east goes to 8236. To be confirmed from the camera in the request.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Independent review 2026-12-31 · ea87550717 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: ea87550717
- verdict: land
- check: miniature_outside_smoke
- source: <storage>/topics/bugfixing-1230/review-337.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
