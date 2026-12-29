---
id: "MAPEDIT.1631"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Clear western channel from beneath streets, guild and shop. Connect wooden pier to open water and keep approaches playable."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
landed: "a7b4de07cb26 2026-12-29"
landed_work: "0b2085230250"
review: {"reviewer": "riverreview-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "1edb6208ae24", "verdict": "land", "check": ["test_frame_land.py", "test_town_room_parts.py", "test_hand_exits_meet.py"], "remaining": "Post-bake inspection. Western gate, pier drop, quay, Golden Knife stair and both hidden ways.", "source": "storage/topics/tharbad-29/river-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "landed": "a7b4de07cb26 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1631 — Tharbad — Clear the western Greyflood and bring the pier to the water

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
## Acceptance

- Clear western channel from beneath streets, guild and shop. Connect wooden pier to open water and keep approaches playable.

## Validation

Capture rooms: 11595 11596 11597 11598 11599 119659 11553 11552 11565 11561 11560 11559 11558 11555 11556 11557
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

“Move the stable onto the bank and keep the river clear”

“Also the gate to the east should clear, The western part also needs a reshape, the river should clear the pier should be leading to the water as well.

The city needs a reshape!”

“But also look at the narrowness of the street, look at bree for inspiration. 

At the same time - this is an important PK city, used to be. So playable area should be well placed”

Straight river west of bridge. Keep true heights and exits, compress or widen the Golden Knife to fit on its north bank with two storeys. Retain the quay and west gate.
Undo by reverting the ticket change.

## Independent review 2026-12-29 · 1edb6208ae24 · riverreview-codex

- reviewer: riverreview-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 1edb6208ae24
- verdict: land
- check: test_frame_land.py, test_town_room_parts.py, test_hand_exits_meet.py
- remaining: Post-bake inspection. Western gate, pier drop, quay, Golden Knife stair and both hidden ways.
- source: storage/topics/tharbad-29/river-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
