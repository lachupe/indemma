---
id: "MAPEDIT.1598"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Tharbad reshaping"
verification: {"visual": "Close the apparent west gaps at 11512 and 11603, support the floating windows visible from 11540. Preserve the open city gates, roads, lower stairs and roof walk."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
stage: "handed-over"
branch: "mapedit/tharbad-inn-29"
worktree: "mume3d-tharbad-inn-29"
stage_note: "Combined Tharbad branch. Verify after bake per <storage>/topics/tharbad-29/postbake.md. Main Street and Inner Yard joint, causeway west parapet and upper windows with roof visible and hidden."
assignment: {"session": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "name": "Tharbad reshaping", "machine": "archalpha", "worktree": "mume3d-tharbad-inn-29", "branch": "mapedit/tharbad-inn-29", "started": "2026-12-29T09:12:28Z"}
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
review: {"reviewer": "secondtown29-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "9ac244c13505", "verdict": "land", "check": ["test_outer_crowns.py", "test_tharbad_details.py", "test_side_hand.py"], "remaining": "Post-bake inspection. Main Street and Inner Yard joint, causeway west parapet and upper windows with roof visible and hidden.", "source": "storage/topics/tharbad-29/second-town29.md", "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f"}
---

# MAPEDIT.1598 — Tharbad — Support the dark windows and close two west gaps

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
4f095fc0336966b8446c69dcb1e52cb6
  rooms: Before the North Gate of Tharbad (11540)
>   stuff is hanging in the air

6bdbc62ddb6603807e8371ecef565691
  rooms: The North-South Road (11603)
>   nothing blocks west now

deac315b15cba26d6d6d1fc49ef1d9d9
  rooms: Main Street (11512)
>   looks like there is an opening in the wall to the west.

## Acceptance

- Close the apparent west gaps at 11512 and 11603, support the floating windows visible from 11540. Preserve the open city gates, roads, lower stairs and roof walk.

## Validation

Capture rooms: 11512, 11508, 11513, 11603, 11602, 11540, 11542, 116474, 11582
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

User “Yes, move the staircase into the city. Sewers start N D. Keep going through the plan.” Inspect the three report images. Confirm the wall backing the paired dark upper windows south of 11542 now that the inn staircase will be below that roof. Keep the 11603 causeway outside the city.
Undo by reverting the ticket change.

## Independent review 2026-12-29 · 14cb748f8059 · wallsreview-codex

- reviewer: wallsreview-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 14cb748f8059
- verdict: land
- check: test_outer_crowns.py, test_tharbad_details.py, test_side_hand.py
- remaining: Check gate approaches, windows, causeway, mansion and yard from both sides after bake.
- source: storage/topics/tharbad-29/walls-review1.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f

## Independent review 2026-12-29 · 9ac244c13505 · secondtown29-codex

- reviewer: secondtown29-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 9ac244c13505
- verdict: land
- check: test_outer_crowns.py, test_tharbad_details.py, test_side_hand.py
- remaining: Post-bake inspection. Main Street and Inner Yard joint, causeway west parapet and upper windows with roof visible and hidden.
- source: storage/topics/tharbad-29/second-town29.md
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
