---
id: "MAPEDIT.1630"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Move stable to bank, clear river, preserve hidden south door, street routes, and plank crossing."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
landed: "52367e46ac7f 2026-12-29"
landed_work: "0b2085230250"
review: {"reviewer": "riverreview-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "1edb6208ae24", "verdict": "land", "check": ["test_plots.py", "test_tharbad_small_baked.py", "test_tharbad_river_bank.py"], "remaining": "Post-bake inspection. Stable threshold and roof, market, planks, final miniature and loading bounds.", "source": "storage/topics/tharbad-29/river-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "landed": "52367e46ac7f 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# MAPEDIT.1630 — Tharbad — Move the stable onto the Greyflood bank

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
1d181d1dcf0dcebb25751248cc03a4b6
  rooms: The Greyflood (11593)
>   i guess the building above is not built this way. It is indeed on the bank of the river

## Acceptance

- Move stable to bank, clear river, preserve hidden south door, street routes, and plank crossing.

## Validation

Capture rooms: 11534 11525 11593 11594 11592 11524 11498 11526
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

The user: “Move the stable onto the bank and keep the river clear”. Supersedes MAPEDIT.1472. “Also the gate to the east should clear, The western part also needs a reshape, the river should clear the pier should be leading to the water as well.

The city needs a reshape!” Follow-up riverfront stage owns gates, west and pier.
Undo by reverting the ticket change.

## Independent review 2026-12-29 · 1edb6208ae24 · riverreview-codex

- reviewer: riverreview-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 1edb6208ae24
- verdict: land
- check: test_plots.py, test_tharbad_small_baked.py, test_tharbad_river_bank.py
- remaining: Post-bake inspection. Stable threshold and roof, market, planks, final miniature and loading bounds.
- source: storage/topics/tharbad-29/river-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
