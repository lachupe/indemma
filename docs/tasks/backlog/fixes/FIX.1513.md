---
id: "FIX.1513"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "with Discovery on and the way not found nothing of the leaf passes into the covered room"}
topic_plan: "self"
fast_check: "covered_side_leaf_smoke"
deep_check: "pictures of the eight ways"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "8d8984495c88 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "399e9cb7b0be", "verdict": "land", "check": ["covered_side_leaf_smoke"], "remaining": "four own-room views; five house-model doors on the covered face; a leaf found while open has no test", "source": "storage/topics/bugfixing-1224b/review-independent-546b.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "8d8984495c88 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1513 — A hidden door's leaf comes through into the room it is secret from
## Goal and scope

Request: from the independent review of FIX.1508 (22 December 2026), ordered by the coordinator: a leaf moved to the room that sees the door comes through into the room it is secret from.
Outcome: with Discovery on and the way not found, nothing of the leaf passes the line into the covered room, and the other room keeps its door. The bake's stopgap list of leaf kinds goes.
Depends on: FIX.1508 (the leaf's seat) and FIX.1503 (the walled house side), both in the branch's base.
Constraints: ADR 0504. Open, found or with Discovery off, the door is drawn as before.

Fact and owner: `way.side_drawn` (`src/runtime/rooms/way_object.gd:filling`), `face.wall` (`bake/side_pieces/side_pieces.py:face_walls`).

## Acceptance

- Discovery on, way shut and unfound: no point of the leaf, nor its collider, passes the line between the rooms while the other face in the same frame is covered. One allowance: a thin leaf in a wall that stands beyond the line, where the cover ends before it.
- From its own room the leaf keeps its outline and front. The door's name is read in that room only.
- Open, found or with Discovery off, the whole leaf is back.
- After the next bake, no way in one frame with one covered face hangs its leaf on that face.

## Validation

- Python: `tests/test_leaf_seat.py`, `tests/test_edges_door_look.py`.
- Smokes: `covered_side_leaf_smoke` (new), `way_object_smoke`, `way_object_rows_smoke`, `hidden_house_side_smoke`, `doors_smoke`, `outdoor_doors_smoke`, `door_leaf_fit_smoke`, `door_leaf_kits_smoke`, `cave_mouths_smoke`, `side_draw_smoke`, `gpu_readback_smoke`, `architecture_smoke`.
- Pictures, unfound, from both rooms and from above: 34334 south, 4029, 3916, 115474, 8309 east, 5940 east, 17068 east, 1048 south.

## Decisions and evidence

- Rule (the worker's choice, passed by the review): the leaf is set back as far as its own wall's face allows, and what is still too deep is pressed flat at the line. Clipping would leave stones hollow from above; moving alone would push them 1.1 m into the open room.
- Count on the bake of 21 December: all 223 ways move (73 with the stopgap), so all 316 ways in one frame with one covered face have the leaf on the open face. Three of the 223 are slabs that become yard gates.
- 69 of 79 covers of hedge, rock or fence are lower than the leaf. At 46 of them the leaf's top becomes visible only with the next bake, 45 through this commit: until then the notch above the cover is empty. The low covers are older. Follow-up: FIX.1517, covers as high as the course beside, and the five fences one can see through (17068 east and 2712 south among them).
- 18810 south is no fault: the gate is drawn 1.59 high behind a cover of 1.78.
- Up to 92 covers in ways between two frames may come out deeper, up to the line. Harmless.
- In 12 ways a model draws, the inner leaf behind the model is kept back too. The model's own door is untouched. Harmless.
- A door whose row names another look once found (85 of the 316) takes it when it is found.

## Handoff / resume

Updated: 2026-12-22
Commit: `fix/leaf-stays-open-side-1513-1222` @ 73aa92bafe, merged into `feat/house-everywhere-1222` as ddb47d543a; there also e6f25c9b94 (the new smoke's `.uid`) and bf914dbbed (`LEAF_KIND` in place of `get_meta("leaf")`, architecture rule `room_meta`)
Implemented: the game rule, the bake rule without the list, a new smoke, facts and the rendering page.
Validation: independent review of 73aa92bafe passed, by reading and counting. No test, Godot or bake was run on it by the author or the reviewer.
Next action: the test machine runs the checks above; then the pictures.
Blockers / unverified: all smokes and Python tests, all pictures, the time the pressing takes when a room is built, and the next bake's rows. The ticket stays open until the checks and the pictures.

## Note 2026-12-24

Checked 2026-12-24 (refix): no new code. The fix 73aa92bafe (with ddb47d543a, e6f25c9b94, bf914dbbed) is already on origin/main, and FIX.1517 (bf80290ffe) builds on it: a leaf higher than the other room's course cover, or behind a fence, is not drawn from that room. Branch fix/1513-door-leaf-1224 has no commit and was not pushed. Nothing was run in this pass (no Godot, tests, gate, bake or screenshots). Still open: covered_side_leaf_smoke and the other checks under Validation have no result in this record; pictures unfound, from both rooms and from above, of 34334 south, 4029, 3916, 115474, 8309 east, 5940 east, 17068 east, 1048 south.

## Note 2026-12-25

2026-12-25 (Bugfixing), main 56b35d0fab, code already on main: all named checks passed on the rented machine, none cached or skipped by name (13 of 13; tmp-1513-checks-1225-1225-052524-179631): test_leaf_seat, test_edges_door_look, covered_side_leaf_smoke and the ten other smokes. Pictures with Discovery on and the ways unfound, from above, of 34334, 4029, 3916, 115474, 8309, 5940, 17068, 1048 (storage/topics/bugfixing-1224b/1513-sheet.png): no leaf stands out into the covered room. Not pictured: the same ways from the other room, at eye height. Proposed for closing by someone other than this session.

## Independent review 2026-12-26 · 770d1556f330 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 770d1556f330
- verdict: land
- check: covered_side_leaf_smoke
- remaining: tests only; four own-room views missing; five house-model doors hang on the covered face
- source: storage/topics/bugfixing-1224b/review-independent-546-1513.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 399e9cb7b0be · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 399e9cb7b0be
- verdict: land
- check: covered_side_leaf_smoke
- remaining: four own-room views; five house-model doors on the covered face; a leaf found while open has no test
- source: storage/topics/bugfixing-1224b/review-independent-546b.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
