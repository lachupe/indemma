---
id: "FIX.2007"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "face_rows_smoke green"}
topic_plan: "self"
fast_check: "face_rows_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "a98fc710ec5a 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "a98fc710ec5a", "verdict": "land", "check": ["face_rows_smoke"], "source": "storage/bugfixing-ten-1227/review-2007.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "a98fc710ec5a 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2007 — face_rows_smoke red on main: the prepared faces of room 15333 differ from the faces worked out live
## Goal and scope

Outcome: the faces prepared for room 15333 are the faces worked out when the room is built, on all four sides.
Evidence: "a prepared face is the face worked out as the room is built: 4 differ" on main, still so on 2026-12-27 21:44 after the second bake.

## Acceptance

- face_rows_smoke is green; the cause of the difference is named with file and line, and no other room is exempted.

## Validation

face_rows_smoke

## Decisions and evidence

See Handoff.

## Handoff / resume

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-nobake-1228
Implemented: CaveRoomField.of_room() sets the room's stretch for every reader (src/runtime/ground/cave_room_field.gd, used by face_input.gd and room_build.gd)
Validation: face_rows_smoke green on the real map, all four sides of 15333; tile_store_smoke case Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: FIX.2140: a room resized in the editor can keep its old rock face

## Evidence

Red on main afe17b05de and 27155dae67 (rented machine, 2026-12-27), all four sides of 15333; everything else in the smoke passes. Look again after the second bake of 27 Dec (fix/bugfixing-joint-1227r) before working on it: a stale row in the baked data would be cured by it.

## Independent review 2026-12-28 · a98fc710ec5a · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: a98fc710ec5a
- verdict: land
- check: face_rows_smoke
- source: storage/bugfixing-ten-1227/review-2007.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
