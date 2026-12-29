---
id: "MAPEDIT.1593"
kind: "mapedit"
status: "needs-verification"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Show the Greyflood below the wooden docks, keep both playable directions and the east wall, and check the west edge against the November instruction."}
topic_plan: "self"
fast_check: "Offline map and geometry checks"
deep_check: "Inspect whole rooms and approaches after bake"
implementers: ["01a2bf6d-8c74-79d2-83a6-f602c358202f", "Tharbad reshaping"]
landed: "5fe6a9abacc2 2026-12-29"
landed_work: "0b2085230250"
review: {"reviewer": "seconddock-codex", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "5fe6a9abacc2", "verdict": "hold", "check": ["test_frame_land.py", "test_hand_exits_meet.py", "test_edges_records.py"], "remaining": "HOLD visual acceptance only. Ready for coordinator package bake. Inspect water W/S from 119659 and headroom beneath gate, street and shop.", "source": "<storage>/topics/tharbad-29/docks-review2.md", "holders": ["seconddock-codex"], "topic": {}, "recorded_by": "01a2bf6d-8c74-79d2-83a6-f602c358202f", "landed": "5fe6a9abacc2 2026-12-29"}
stage: "live"
stage_note: "Missing to close: the rest of the work: HOLD visual acceptance only. Ready for coordinator package bake. Inspect water W/S from 119659 and headroom beneath gate, street and shop.; a closing verdict (the review of 2026-12-29 by seconddock-codex says hold); camera unclear: the text of MAPEDIT.1593 names request 11895a6dc8bf3b50b3ea5513ab4ebd7e; say whose request it is with task_index.py set MAPEDIT.1593 --request=ID, or --drop-request=ID --note=WHY where it is only quoted"
---

# MAPEDIT.1593 — Tharbad — Greyflood water around the wooden docks

## Request

2026-12-29, Tharbad reshaping. “So, start reshaping Tharbad. Start with Chapman's Lane and work through the plan.”
11895a6dc8bf3b50b3ea5513ab4ebd7e
  rooms: On the Docks (119659)
>   the river to the west and south is missing

## Acceptance

- Show the Greyflood below the wooden docks, keep both playable directions and the east wall, and check the west edge against the November instruction.

## Validation

Capture rooms: 119659, 11553, 11597, 11598, 11599, 11596, 11595
Inspect the whole rooms and approaches after bake.

## Edit and acceptance

119659 stays north of the water approach and south of 11553. The south open_water side has no adjoining reach today. Investigate the lower river and keep the west gate between inside and outside water. MAPEDIT.480 asked for a wall to the west, check decision before replacing it.
Undo by reverting the ticket change.

## Note 2026-12-29

Lead proposal, no wall reversal. Retain the existing low west wall (MAPEDIT.480) with river beyond per the December report. In a simplified local frame with room positions from the 224-room survey, the west gate bend puts 64/64 samples in water west and south vs 0/64 today, while keeping the guild and bank dry. See <storage>/topics/tharbad-29/dock-probe.py and dock-probe.txt. Verify west gate headroom and both directions post-bake.

## Independent review 2026-12-29 · 5fe6a9abacc2 · seconddock-codex

- reviewer: seconddock-codex
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 5fe6a9abacc2
- verdict: hold
- check: test_frame_land.py, test_hand_exits_meet.py, test_edges_records.py
- remaining: HOLD visual acceptance only. Ready for coordinator package bake. Inspect water W/S from 119659 and headroom beneath gate, street and shop.
- source: <storage>/topics/tharbad-29/docks-review2.md
- holders: seconddock-codex
- recorded_by: 01a2bf6d-8c74-79d2-83a6-f602c358202f
