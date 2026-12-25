---
id: "BAKE.102"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.177"]
owner: "unassigned"
verification: {"measurement": "seconds of steps 5 and 7 and of the whole bake before and after; the land differs from the last world with the pass only at the points the pass had moved"}
topic_plan: "self"
fast_check: "tests/test_bake_recipe.py"
deep_check: "the small step against the kept bake's pieces, rehearsal bake, next normal bake"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
landed: "47c3e158bf5a 2026-12-23"
landed_work: "47c3e158bf5a"
review: {"reviewer": "Fresh reader of the land laid once", "day": "2026-12-22", "sha": "47c3e158bf", "verdict": "land", "check": ["test_step_folders.py", "test_answered_sides.py", "test_land_hand_over.py", "found_equivalence_smoke"], "measured": "2 of 2 conditions met: merged with FIX.1305 with both red tests repaired, and every named Godot smoke green, found_equivalence last (732 s, 910aeb59db)", "remaining": "step 5 whole on the real map: its time and memory at the hand-over", "source": "<storage>/bake-review-1221/checks/review/REVIEW-102.md", "topic": {}, "recorded_by": "unregistered", "landed": "47c3e158bf5a 2026-12-23"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.102 — Step 7 lays the whole land a second time: the pass goes, a small step keeps what it really gives
## Goal and scope

Request: the user, 2026-12-22, on the question whether step 7's second pass over the land may go: "And I guess I agree - get rid of it." Before that, 2026-12-21, on the
study of every bake step: "Is the calculation required in bake at all?"
Outcome: the land is laid once, in step 5. Step 7's pass, the notch it cuts for 117 ledge courses and step 6w's `ledge_course` pieces are deleted. A small step without a
land grid keeps what the pass gave besides the land:
1. the answered edges: 493 of 75,459 carry 6e's answers (`edge_land/answered_edges.py` `export`, `coarse_plan/coarse_bodies.py` `carry`);
2. the side plan: 28 of 36,326 rows (`side_pieces/side_compose.py` `main`);
3. `ledges.json`, for as long as 8s, 8 or 10 read it. The game loads it and never uses it.
The readers of step 7's files (7s, 7k, 8o, 8i, 8f, 8 and the game) read step 5's.
Depends on: FIX.1305 part a (rock ledges that stand out of the face). This ticket takes over part b of FIX.1305 (the notch and its pieces go).
Constraints: ADR 0523 (the land is laid once). One owner per fact, the old path deleted in the same branch (ADR 0019).
Not in scope: `world.json` cut into parts, and the land's passes only where a room moved (BAKE.108, BAKE.164).

Fact and owner: the land's heights, `tools/facts.py who`; step 5's owner stays, step 7 stops being a writer.

## Acceptance

- No step after 5 writes the land grid; a contract test forbids it.
- Against the last world with the pass, the land differs only at points the pass had moved: 109 of 52,626,176 on 2026-12-21, by at most 0.36 units.
- The answered edges and the side plan are the same as with the pass.
- No notch, no `ledge_course` piece and no reader of either is left.
- The checks of the land run right after the small step (with the Tests session's step 7y).
- A bake is shorter by about 340 s, small or full, and the small step's own seconds stand in the ticket.

## Validation

Fast: Python tests of the small step against the pieces of a kept bake: the answered edges and the side plan equal. Deeper: the next normal bake, its land files compared
with the kept world's, the seconds of the steps, and pictures of three ledges.

## Decisions and evidence

- ADR 0523. Decided by the user on 2026-12-22.
- `<storage>/bake-review-1221/steps/7.md`: what the pass reads, does and leaves, measured on the bakes of 14 to 21 December. The game draws 6 ledges and 110 ladders with
  the pass and without it, because the pass's own last stage writes the land over the notches.
- The small step's 30 to 50 s are a guess from the clocks of the old step.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: after FIX.1305 part a has landed, one branch: the small step, the readers on step 5's files, the pass and the notch deleted
Blockers / unverified: FIX.1305 part a needs a bake first

## From FIX.1305's owner, 2026-12-22

Agreed that part b moves here, no code exists for it. (1) tools/world_bake.py:357,370,380 use --ledges also as the switch of stage two that picks the answered edges: the switch needs its own name or goes with the pass. (2) Left over from part a: the ground_ways wording in data/count_bands.json, the unused plan_ledges, LandLayout.ledge() and ledges_shipped(). (3) Step 6w shares part a's planner, so its cuts move outward until they are removed, and the number of ledges (107 on today's land) can shift once more: run tests/ledge_walk.py on the result.

## Independent review 2026-12-22 · 47c3e158bf · Fresh reader of the land laid once

- reviewer: Fresh reader of the land laid once
- day: 2026-12-22
- sha: 47c3e158bf
- verdict: land
- check: test_step_folders.py, test_answered_sides.py, test_land_hand_over.py, found_equivalence_smoke
- measured: 2 of 2 conditions met: merged with FIX.1305 with both red tests repaired, and every named Godot smoke green, found_equivalence last (732 s, 910aeb59db)
- remaining: step 5 whole on the real map: its time and memory at the hand-over
- source: <storage>/bake-review-1221/checks/review/REVIEW-102.md
- recorded_by: unregistered

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
