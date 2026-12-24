---
id: "FIX.1639"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-99"
verification: {"test": "a smoke presses a button in a popup window and clicks by screenshot pixel; a play session's ticket upload goes to a dead address"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/inspector_smoke.gd and the play server's Python tests"
deep_check: "the windows play test on the stand-in"
review: {"reviewer": "Opus reviewer subagent", "day": "2026-12-24", "sha": "e37341fe08", "verdict": "land", "check": ["inspector_smoke"], "source": "subagent a570b07424a98bb7b, second report", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "mume-99"]
stage: "baking"
branch: "fix/play-drive-dialogs-1224@e37341fe08"
worktree: "mume3d-play-drive"
stage_note: "package wide1224"
assignment: {"session": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "name": "mume-99", "machine": "archalpha", "worktree": "mume3d-play-drive", "branch": "fix/play-drive-dialogs-1224@e37341fe08", "started": "2026-12-24T11:24:29Z"}
---

# FIX.1639 — Play-test driving: popup dialog buttons invisible to press, click coordinates differ from screenshot pixels, open panels missing from windows, ticket uploads not blocked in test sessions
## Goal and scope

Request: the user, 2026-12-24: "what can you now test extra, using the connection and taking screenshots? [...] You can click in dialogs, can you?" and "Keep working on testing and fixing".
Outcome: the play tool presses popup windows' buttons, click places are pixels of its pictures, `windows` names open windows, and a test session uploads nothing. Game behaviour unchanged.

## Acceptance

- `press` and `buttons` reach a popup window's buttons.
- `click X Y` takes picture pixels.
- A test session's ticket upload goes to a dead local address.

## Validation

inspector_smoke (popup_buttons, windows) and test_play_server.py (class Uploading).

## Decisions and evidence

Found by trying the play server on the stand-in, 2026-12-24.
