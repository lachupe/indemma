---
id: "FIX.749"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.749 — 14677 A Small Knoll: a black square stands in the land under the cliff; 14679 has rocks floating overhead (after the Crevice rework)
## Goal and scope

After the Crevice rework (MAPEDIT.1281-1283, landed in package 2, 11-30), the orbit picture of 14677 A Small Knoll
(storage/tmp/shots-rework1130/after-b02/r14677-orbit.png) shows a black square standing on the sand under the cliff,
north of the player, and the eye picture of 14679 Down a Steep Slope (after-b02/r14679-e180.png) shows two dark rocks
and a tree stump floating overhead. Both were in the before pictures too, so the rework did not make them. The black
square looks like a way-in's bare opening with no model or seat (B3).

## Acceptance

- No black square at 14677; whatever stands there is a seated way-in or nothing.
- No rock or prop floating over 14679's walk.

## Validation

tools/entrance_report.py (the mouth at 14677); pictures at 14677 (orbit) and 14679 (eyes 180).

Named checks: tests/test_entrance_report.py asserts that no way-in stands as a bare opening without a model or seat; a new test: test_no_floating_props_over_walk.py (to be written by the fix: no prop floats over a room's walk).

## Decisions and evidence

Seen by the Caves track, 2026-12-01. Block B3 (way-in seats) for the square; B11 (models on sockets) for the floating
props. The map edits themselves (squeeze, drop, door) are judged in the coordinator's verify step.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing; filed by the Caves track
Validation: none yet
Next action: run the entrance report for 14677's mouth and read the props over 14679 from the bake's props layer
Blockers / unverified: none

## Capture

Capture rooms: 14677, 14679
Look from the south at the cliff of 14677, and from the east from inside 14679.
## State 2026-12-17 (old bugs batch 13): the black square is fixed at its cause; 14679 wants one picture

- Black square at 14677: the dark 'recess' sheet bake/side_pieces/side_frame.py laid in a rock face's course
  (14677:north|14679:south among 28), found and removed by fix/flying-doors (f252c7d4ed, landed with pkg27bake 39b91c9358,
  2026-12-11; MAPEDIT.1346); tests/frame_pieces_ratchet.json holds unheld frame pieces at 0. The 2026-12-11 picture of
  14677 (MAPEDIT.1346) shows rocks and no black square.
- Rocks floating over 14679: the class is FIX.792's (side pieces laid at the higher room's floor; 392ad3baac, 2026-12-02,
  done), and today's release verify passes its support rule. The tree stump is a prop, not a side piece, and is not
  proved; 14676's ledge stands at least 8 over 14679 (heights_hand, MAPEDIT.1281), so rocks seen overhead may be on that ledge.
Picture wanted of today's main: 14679 eyes 180 (looking up at 14676's ledge) and 14677 orbit looking north at the door.
Close when both are clean.

## Note 2026-12-24

Pictures of main 4dcbcb31f4 looked at 2026-12-24 (storage/rented/results/pictures-bugfixing-c-1224-1224-031912-526599/pics/r14677-orbit.png, r14679-e180.png). 14677: no black square; the dark slits by the cliff are the shaded sides of rock columns. 14679: no stump and no rocks overhead. Not clean: the big boulder left of the way shows its underside over the slope, so it may not be seated. Open for that boulder alone.

## Look 2026-12-25

The black square at 14677 is gone (a cleft with a small seated door stands there) and nothing floats over 14679's walk. Still wrong, seen by Bugfixing in storage/rented/results/tmp-look-1225-1225-103229-3585921/pics/r14677-orbit.png: pale egg-shaped boulders stick to the steep cliff behind 14677 (about x 380 y 80, x 925 y 40, x 890 y 200). Goes on with FIX.1352's worker.

## Boulders on the cliff, 2026-12-25

The pale boulders behind 14677 are side pieces (14677 north, 14679 south, 14676, 14678 east) on land of 45 to 75 degrees. bake/side_pieces/piece_footing.py footing() has no slope limit; it sinks a piece until its ring is buried. The class is large: of 146,744 stones on the map 29,969 lie on land steeper than 45 degrees, 8,246 steeper than 65. Refusing them would thin the cliffs everywhere, so it is a choice of look for the user (recommended: seat tall stones flat into faces over 45 degrees, tried on one place first). Not started. Findings: storage/topics/bugfixing-1224b/1352-findings.md

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: user's choice on the boulders is still unasked or unanswered. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
