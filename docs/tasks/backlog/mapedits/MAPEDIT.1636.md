---
id: "MAPEDIT.1636"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Offset the crossing east per Plank-study.png, with 10 m of 1.8 m boards on muddy banks across 8 m of water, open east tracks and narrow northern approach above the lane."}
topic_plan: "self"
fast_check: "Compare solved layout, water and route geometry"
deep_check: "Inspect full approaches after package bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
landed: "c153d0bdd777 2026-12-29"
landed_work: "6cdd932d4bfd"
review: {"reviewer": "secondlook-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "69b71ea75bcd", "verdict": "land", "check": ["test_tharbad_details.py", "test_tharbad_river_bank.py", "built_floor_smoke"], "remaining": "Post-bake inspection. Water from above, supports from river, dry standing area, both ends and tracks, lower lane and upper storey visibility.", "source": "storage/topics/tharbad-29/south-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "landed": "c153d0bdd777 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1636 — Tharbad short eastern planks and lower channel

## Request

“May be the planks bridge is much narrower. May be it is closer to the east side of the room, because it is at the buildings. and may be it may also be shorter?” Approved 29 December 2026, “Ok, lets go with this concept!”

## Acceptance

- Offset the crossing east per Plank-study.png, with 10 m of 1.8 m boards on muddy banks across 8 m of water, open east tracks and narrow northern approach above the lane.

## Validation

Capture rooms: 11526 11527 11573 11575 11592 11590

Inspect both approaches and all turns after bake. Compare the approved drawing and solved rectangles in storage/topics/tharbad-29. Undo by reverting this follow-up.

## Independent review 2026-12-29 · 69b71ea75bcd · secondlook-codex

- reviewer: secondlook-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 69b71ea75bcd
- verdict: land
- check: test_tharbad_details.py, test_tharbad_river_bank.py, built_floor_smoke
- remaining: Post-bake inspection. Water from above, supports from river, dry standing area, both ends and tracks, lower lane and upper storey visibility.
- source: storage/topics/tharbad-29/south-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
