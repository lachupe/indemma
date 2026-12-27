---
id: "FIX.2072"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Communications window can be moved"
requests: ["c9edef4f58e217ce11c712b5841fb491"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "ticket smoke"
deep_check: "landing gate"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "985fd8b155c6", "verdict": "land", "check": ["comms_window_move_smoke", "window_move_resize_smoke", "room_window_interaction_smoke"], "source": "<storage>/reviews-1227/review-comms-moves-985f.md", "held_by": ["Reviews (Antigravity)"], "answers": "985fd8b155 commits tests/comms_window_move_smoke.gd.uid and tests/tiers.txt entry (both verified on integration/client-fixes-1227 too), re-keeps clamped rect in WindowFrame.moving(), and clamps resize point to bounds_of(panel).end; rented 16/16 and joint 9/9 pass incl. room_window_interaction_smoke", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "92ee9db9-4e55-42f1-beaa-d2be05120150", "Communications window", "Communications window can be moved"]
stage: "handed-over"
branch: "feat/comms-see-through-1227b@a293b43d11e63caafdd8ed1d1763863abe4ba4c2"
worktree: "comms-1227b"
stage_note: "In feat/comms-see-through-1227b, gate 92 of 92 at a293b43d11."
assignment: {"session": "92ee9db9-4e55-42f1-beaa-d2be05120150", "name": "Communications window can be moved", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "comms-1227b", "branch": "feat/comms-see-through-1227b@a293b43d11e63caafdd8ed1d1763863abe4ba4c2", "started": "2026-12-27T19:17:51Z"}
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
