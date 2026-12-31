---
id: "FIX.2435"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["7dfe95c7dbb1a48cd5a42652f820394a"]
verification: {"scenario": "Opening 8150 east slides the boulder sideways"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
landed: "d84d84f1edb4 2026-12-31"
landed_work: "2e3b7bc50798"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "2e3b7bc507", "verdict": "land", "check": ["heap_door_smoke", "door_leaf_fit_smoke"], "source": "<storage>/topics/bugfixing-1230/review-340.md", "landed": "d84d84f1edb4 2026-12-31", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "shots"
stage_note: "Missing to close: the picture check (the request stores a camera) \u00b7 planned: scenario \u00b7 Opening 8150 east slides the boulder sideways"
---

# FIX.2435 — Vast Cavern: the boulder door slides down into the floor; it should slide left or right
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> this exit slides DOWN, should slide left or right

Room 8150 (Vast Cavern), request 7dfe95c7dbb1a48cd5a42652f820394a, picture `<keep>/finds/request-pictures/7dfe95c7dbb1a48cd5a42652f820394a.webp`, camera `{"fov_degrees": 72, "heading_degrees": 70, "looking_down_degrees": -0.1, "position": [6752, -7.65, 547]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- Opening 8150 east moves the boulder to the left or the right, and closing brings it back; the way is clear when open.
- Every way whose leaf is one boulder moves the same way.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- Map seed: 8150 east to 8151 is a door; the room says "A huge boulder to the east seems to be blocking some kind of entrance"; the door leaf is read as `boulder`.
- Probably `door.slide = Vector3.DOWN * tall` in src/runtime/rooms/way_looks/rubble_look.gd. That line serves every rubble and boulder way, and a heap of small stones may keep it; the user asks it for this exit. A boulder needs room beside the opening to roll into. Not run.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Independent review 2026-12-31 · cbf9fa7e7813 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: cbf9fa7e7813
- verdict: land
- check: heap_door_smoke, door_leaf_fit_smoke
- source: <storage>/topics/bugfixing-1230/review-322.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 145464c75a · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 145464c75a
- verdict: land
- check: heap_door_smoke, door_leaf_fit_smoke
- source: <storage>/topics/bugfixing-1230/review-327.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 2e3b7bc507 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 2e3b7bc507
- verdict: land
- check: heap_door_smoke, door_leaf_fit_smoke
- source: <storage>/topics/bugfixing-1230/review-340.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-31

31 Dec: picture of main 2081f0838b from the ticket's own camera, looked at by Bugfixing: storage/topics/bugfixing-1230/landed-look.jpg (2432 shut lid over the way down; 2433 one pair of halves, no dark doorway before it; 2435 boulder shut in its opening, its sideways slide is not in a still).
