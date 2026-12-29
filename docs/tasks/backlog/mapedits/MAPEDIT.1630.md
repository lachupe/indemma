---
id: "MAPEDIT.1630"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Move stable to bank, clear river, preserve hidden south door, street routes, and plank crossing."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
stage: "handed-over"
branch: "mapedit/tharbad-inn-29"
worktree: "mume3d-tharbad-inn-29"
stage_note: "Combined Tharbad branch. Verify after bake per <storage>/topics/tharbad-29/postbake.md. Stable threshold and roof, market, planks, final miniature and loading bounds."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-inn-29", "branch": "mapedit/tharbad-inn-29", "started": "2026-12-29T11:47:21Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
review: {"reviewer": "riverreview-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "1edb6208ae24", "verdict": "land", "check": ["test_plots.py", "test_tharbad_small_baked.py", "test_tharbad_river_bank.py"], "remaining": "Post-bake inspection. Stable threshold and roof, market, planks, final miniature and loading bounds.", "source": "storage/topics/tharbad-29/river-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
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
