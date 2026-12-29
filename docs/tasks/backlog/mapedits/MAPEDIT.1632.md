---
id: "MAPEDIT.1632"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Clear eastern channel, retain water gate and keep stairs and crossing playable."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
stage: "handed-over"
branch: "mapedit/tharbad-inn-29"
worktree: "mume3d-tharbad-inn-29"
stage_note: "Combined Tharbad branch. Verify after bake per <storage>/topics/tharbad-29/postbake.md. East gate from both sides, pipe, tracks and stair landing."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-inn-29", "branch": "mapedit/tharbad-inn-29", "started": "2026-12-29T11:47:45Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
review: {"reviewer": "riverreview-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "1edb6208ae24", "verdict": "land", "check": ["test_hand_exits_meet.py", "test_frame_land.py", "test_tharbad_details.py"], "remaining": "Post-bake inspection. East gate from both sides, pipe, tracks and stair landing.", "source": "storage/topics/tharbad-29/river-review2.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
---

# MAPEDIT.1632 — Tharbad — Clear the east water gate beneath the city wall

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
## Acceptance

- Clear eastern channel, retain water gate and keep stairs and crossing playable.

## Validation

Capture rooms: 11590 11591 11846 11592 11573 11574 11575 11526 11497
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

“Move the stable onto the bank and keep the river clear”

“Also the gate to the east should clear, The western part also needs a reshape, the river should clear the pier should be leading to the water as well.

The city needs a reshape!”

“But also look at the narrowness of the street, look at bree for inspiration. 

At the same time - this is an important PK city, used to be. So playable area should be well placed”

Keep arch, water route, hidden gate and stairs in the wall. Separate unrelated ceiling or street obstruction from navigable channel.
Undo by reverting the ticket change.

## Independent review 2026-12-29 · 1edb6208ae24 · riverreview-codex

- reviewer: riverreview-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 1edb6208ae24
- verdict: land
- check: test_hand_exits_meet.py, test_frame_land.py, test_tharbad_details.py
- remaining: Post-bake inspection. East gate from both sides, pipe, tracks and stair landing.
- source: storage/topics/tharbad-29/river-review2.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
