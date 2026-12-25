---
id: "FIX.1610"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "7013 seen from the south shows the river under the natural rock bridge and no gateway"}
topic_plan: "self"
fast_check: "test_side_frame: an arch stands only in a built wall on both sides"
deep_check: "test_lone_arches_baked after the bake: every client arch has built wall on both sides"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedit workers session", "Mapedits"]
landed: "3e987885604f 2026-12-24"
landed_work: "2f4ff73fd9e8"
review: {"reviewer": "independent Opus review, fresh context", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "3e987885604f", "verdict": "land", "check": ["test_side_frame.py"], "remaining": "gate, bake, picture 7013 from the south", "source": "<storage>/mapedit-batch/1223/reports/review-1610.md", "topic": {}, "recorded_by": "920c6d17-8ad0-4929-8bcc-6df922eaad44", "landed": "3e987885604f 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1610 — An arch counts bushes, fences and boulders as its wall: 24 arches still stand in the open
## Goal and scope

Request: the user, 2026-12-23, on 7013 North Bruinen: "about 4, room 7013 - yes, if needed. And remove the stupid archway in open, i thought we got rid of all of them" (MAPEDIT.111). Before: "Never put a single archway anywhere. Never" (2026-12-17), "thats archway with a wall, not without it" (2026-12-18).
Cause: arch_stands() (bake/side_pieces/side_frame.py) asked for any piece of the side on both sides of the way, so bushes, reeds, fences and boulders counted as the arch's wall. At 7013 the words name the natural bridge overhead (7014), and a kit's stone gateway stood in the bank's bushes.
Outcome: an arch the client stands needs built wall (a wall kit, stone wall, ruin wall) on both sides. 24 of the 579 arches of the bake of 2026-12-23 12:31 go: 106056, 11012, 112241, 11329, 114313, 116552, 117061, 12846, 153, 16827, 20830, 21070, 21658, 3028, 3425, 563, 5733, 7010, 7012, 7050, 7062, 7228, 7332, 8013. Door frames: none stands in the open.
Of these, words name a wooden arch in a hedge or on a garden path at 3425/4590 and 11329/11330; they go too, by the user's rule.
Depends on: FIX.1600 (the branch stands on it; it drops the arches nobody names).
Constraints: ADR 0427.
Fact and owner: `prop.arch`; the client's edge arch: side_frame.arch_stands().

## Acceptance

- 7013 north, 7012 and the ways 7050 west and 7062 north stand no gateway.
- No arch of `side_pieces.bin`'s `arches` stands without built wall on both sides (tests/test_lone_arches_baked.py, after the next bake).
- Arches in kit walls and stone walls stay: 555 of 579.

## Validation

Capture rooms: 7013

test_side_frame.py, test_never_a_lone_arch.py, test_lone_arches_baked.py (after the bake). Picture: 7013 from the south, looking north at the natural bridge.

## Independent review 2026-12-23 · 3e987885604f · independent Opus review, fresh context

- reviewer: independent Opus review, fresh context
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 3e987885604f
- verdict: land
- check: test_side_frame.py
- remaining: gate, bake, picture 7013 from the south
- source: <storage>/mapedit-batch/1223/reports/review-1610.md
- recorded_by: 920c6d17-8ad0-4929-8bcc-6df922eaad44

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
