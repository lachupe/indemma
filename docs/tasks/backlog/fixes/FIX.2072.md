---
id: "FIX.2072"
kind: "fix"
status: "done"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["c9edef4f58e217ce11c712b5841fb491"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "ticket smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "92ee9db9-4e55-42f1-beaa-d2be05120150", "Communications window", "Communications window can be moved"]
landed: "985fd8b155c6 2026-12-27"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "985fd8b155c6", "verdict": "land", "check": ["comms_window_move_smoke", "window_move_resize_smoke", "room_window_interaction_smoke"], "source": "<storage>/reviews-1227/review-comms-moves-985f.md", "held_by": ["Reviews (Antigravity)"], "answers": "985fd8b155 commits tests/comms_window_move_smoke.gd.uid and tests/tiers.txt entry (both verified on integration/client-fixes-1227 too), re-keeps clamped rect in WindowFrame.moving(), and clamps resize point to bounds_of(panel).end; rented 16/16 and joint 9/9 pass incl. room_window_interaction_smoke", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "985fd8b155c6 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2072 — The Communications window cannot be moved
## Goal and scope

Request (the user, in game, 2026-12-27): "cannot move dialog of communications around."
Outcome: Communications moves and keeps its place as the other game windows do.

## Acceptance

- Dragging its head moves the window; the place is kept between starts; its reset puts it back.

## Validation

A smoke that drags the window and opens it again.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/c9edef4f58e217ce11c712b5841fb491.webp`. It is mounted as an overlay (src/runtime/hud/text_dialogs.gd ensure_comms_drawer), outside the moving of FEAT.684.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · e55237806bde · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: e55237806bde
- verdict: hold
- check: comms_window_move_smoke, window_move_resize_smoke
- remaining: tests/comms_window_move_smoke.gd lacks committed .uid (uid_check.py / quick_gate.sh / handover_check.py fail) and tests/tiers.txt entry (tiers.py --check / text_check.py fail); also missing on integration/client-fixes-1227 @ 947cda1df1
- source: <storage>/reviews-1227/review-comms-moves.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · e55237806bde · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: e55237806bde
- verdict: hold
- check: comms_window_move_smoke, window_move_resize_smoke, room_window_interaction_smoke
- remaining: tests/comms_window_move_smoke.gd still lacks committed .uid on integration @ f754fd6757 (tiers.txt was added in f754fd6757); joint-smokes-1227e failed room_window_interaction_smoke.gd:109 (window_frame.gd:140 bounds_of left edge clamps Details size below remembered)
- source: <storage>/reviews-1227/review-console-merge-1227.md
- holders: Reviews (Antigravity)
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · 985fd8b155c6 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 985fd8b155c6
- verdict: land
- check: comms_window_move_smoke, window_move_resize_smoke, room_window_interaction_smoke
- source: <storage>/reviews-1227/review-comms-moves-985f.md
- held_by: Reviews (Antigravity)
- answers: 985fd8b155 commits tests/comms_window_move_smoke.gd.uid and tests/tiers.txt entry (both verified on integration/client-fixes-1227 too), re-keeps clamped rect in WindowFrame.moving(), and clamps resize point to bounds_of(panel).end; rented 16/16 and joint 9/9 pass incl. room_window_interaction_smoke
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
