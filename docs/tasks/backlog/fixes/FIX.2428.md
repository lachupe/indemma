---
id: "FIX.2428"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
requests: ["bdb2edc55f070342111270c94dab0691"]
verification: {"scenario": "The ladder down from 5549 touches the bridge"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "mume-bc"]
stage: "in-progress"
branch: "fix/seen-1230-new"
worktree: "mume3d-bf-2426"
stage_note: "With the tickets on things drawn wrongly of 30 Dec, one worker"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2426", "branch": "fix/seen-1230-new", "started": "2026-12-30T20:20:34Z"}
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
