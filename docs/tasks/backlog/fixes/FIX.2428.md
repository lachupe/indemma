---
id: "FIX.2428"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["bdb2edc55f070342111270c94dab0691"]
verification: {"scenario": "The ladder down from 5549 touches the bridge"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-bc"]
landed: "d74301ed43a6 2027-01-01"
landed_work: "bc61227e00b9"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "bc61227e00", "verdict": "land", "check": ["test_ground_ways.py"], "source": "<storage>/topics/bugfixing-1230/review-346.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "d74301ed43a6 2027-01-01"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2428 — The Last Bridge: the ladder down hangs free, away from the bridge
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> the ladder is not attached at the bridge

Room 5549 (The Last Bridge), request bdb2edc55f070342111270c94dab0691, picture `<keep>/finds/request-pictures/bdb2edc55f070342111270c94dab0691.webp`, camera `{"fov_degrees": 40, "heading_degrees": 94.6, "looking_down_degrees": 42.4, "position": [4671.39, 18.69, 669.3]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- The ladder down from 5549 starts at the bridge's own edge and touches it, seen from above and from the bank.
- The same holds for other ways down beside a bridge model; count them before and after.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture is at night: the down arrow stands over the dark water a good way south-west of the parapet, and the ladder itself can hardly be seen.
- Map seed: 5549 down to 5774 is a hidden door. The bridge is the model `opening_last_bridge` (tooltip in the picture), so the ladder's place is probably worked out from the room and not from the model's edge. Not measured.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Independent review 2026-12-31 · bc61227e00 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: bc61227e00
- verdict: land
- check: test_ground_ways.py
- source: <storage>/topics/bugfixing-1230/review-346.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
