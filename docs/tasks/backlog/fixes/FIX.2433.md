---
id: "FIX.2433"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["962bd87e937daf73d6ee30cd8de62138"]
verification: {"scenario": "9387 north shows one leaf, shut and open"}
topic_plan: "self"
fast_check: "a check of the rule that fails before the fix"
deep_check: "landing gate and a picture from the stored camera"
track: "Bugfixing"
landed: "b82242711514 2026-12-31"
landed_work: "2e3b7bc50798"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "2e3b7bc507", "verdict": "land", "check": ["rock_door_leaves_smoke", "outdoor_ways_rule_smoke"], "source": "<storage>/topics/bugfixing-1230/review-340.md", "landed": "b82242711514 2026-12-31", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2433 — Goblins' Pass: the door north has two leaves
## Goal and scope

Request: the user, 2026-12-30, by #createticket, client 0.6.0. The words verbatim:

> exit N has two doorleafs

Room 9387 (Goblins' Pass), request 962bd87e937daf73d6ee30cd8de62138, picture `<keep>/finds/request-pictures/962bd87e937daf73d6ee30cd8de62138.webp`, camera `{"fov_degrees": 72, "heading_degrees": 19.9, "looking_down_degrees": 17.6, "position": [7021, 1.55, 784]}`.

Outcome: as under Acceptance, cured at the cause for every place of the kind.
Constraints: a change of bake code or hand layers waits for the next planned bake; say so in the ticket (docs/contracts/bake-rules.md).

## Acceptance

- 9387 north shows one door, shut and open, from both sides. Like every rock door of the kind it stays a pair of halves that open together; no second dark doorway stands before it (corrected 2026-12-30, decided by the Bugfixing session, not by the user).
- A count over all rock doors with a room behind them finds none with a dark doorway before the door and none with more than its two halves.

## Validation

A check of the rule that fails on the state of 2026-12-30 where one can be written, then a picture from the stored camera.

## Decisions and evidence

Read from the picture and the data at filing, not run in the game:

- The picture shows an open doorway north: a pale stone leaf standing on the left and a brown leaf or frame in the opening. `open exit north`, `close exit north` were typed just before.
- May be cured already: main has "a doorway no longer gets a second door leaf" since 2026-12-30 (731f6772f3, bfe3f8e1bf), later than client 0.6.0. That fix is about house models; this is a cave door with a stone leaf. Look on today's main first; if cured, say so here with the check.
- Map seed: 9387 north to 9386 is a hidden door.

## Handoff / resume

Implemented: nothing yet
Next action: Bugfixing

## Decided 2026-12-30 (Bugfixing session, not the user)

The door stays a pair of halves that open together, like every rock door of the kind. What went is the second dark doorway that stood before it. The acceptance lines above are corrected in that sense.

## Independent review 2026-12-31 · cbf9fa7e7813 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: cbf9fa7e7813
- verdict: land
- check: rock_door_leaves_smoke, outdoor_ways_rule_smoke
- source: <storage>/topics/bugfixing-1230/review-322.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 145464c75a · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 145464c75a
- verdict: land
- check: rock_door_leaves_smoke, outdoor_ways_rule_smoke
- source: <storage>/topics/bugfixing-1230/review-327.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-31 · 2e3b7bc507 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 2e3b7bc507
- verdict: land
- check: rock_door_leaves_smoke, outdoor_ways_rule_smoke
- source: <storage>/topics/bugfixing-1230/review-340.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-31

31 Dec: picture of main 2081f0838b from the ticket's own camera, looked at by Bugfixing: storage/topics/bugfixing-1230/landed-look.jpg (2432 shut lid over the way down; 2433 one pair of halves, no dark doorway before it; 2435 boulder shut in its opening, its sideways slide is not in a still).

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
