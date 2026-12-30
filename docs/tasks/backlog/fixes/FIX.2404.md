---
id: "FIX.2404"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it. Similarly, caves, entrances - check all assigned tickets", "day": "2026-12-30", "source": "chat with the Bugfixing session, about 22:00", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-30"
---

# FIX.2404 — face_rows_smoke is red on main at 38534 south: a rock face stands above a wall that stops short
## Goal and scope

Request: found on 2026-12-30 while checking FIX.2240. On main 67464d597f and on the branch alike: 'the wall of the room's south side stops short of its drop: 6.35 of 4.60' and 'a face stands above that wall'. Related places: FIX.1756 and FIX.1725 name 38534 south.
Not decided: whether the baked wall changed or the smoke's room no longer fits its check.

## Acceptance

- face_rows_smoke is green on main, with the cause named (bake, client or the check itself).
- 38534 south shows no rock face over its wall.

Capture rooms: 38534

## Note 2026-12-30

2026-12-30: FIX.2390 (e8766e7417) no longer pins room 38534 in face_rows_smoke; it picks short walls by rule. Its reviewer read the quoted failures as a stale check, not a wall fault; this was not checked in game. Look at 38534 south before closing either way.

## Note 2026-12-30

30 Dec, Bugfixing: read as a stale check, not a fault of the game: at 38534 south the wall (6.35) is taller than the drop (4.60), and the run found no rock face beside the doorway; face_rows_smoke passes on fix/reds-1230 (results fix-reds-1230-1230-180237-2086228). Not proven: a picture of the doorway, and which bake raised the wall.

## Note 2026-12-30

face_rows_smoke is green (run scratch-bf-check-main-1230-1230-230914-2068675 on main dd87acf460, 2026-12-30), and the picture of 38534 south shows a whole wall up to the ceiling and no rock face over it (caves-sheet-1.jpg). Red before tonight's bake, green on it: the baked wall changed, not the check.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it. Similarly, caves, entrances - check all assigned tickets

Source: chat with the Bugfixing session, about 22:00. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
