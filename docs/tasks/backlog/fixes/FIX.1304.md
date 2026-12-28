---
id: "FIX.1304"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No small way-in piece or stands:room model floats over its land or sinks past its door's floor", "visual": "Waymarks, cave knobs and the hand stands:room seats (5705, 87, 16444, 16292, 113722) sit on land with no rock plinth"}
topic_plan: "self"
fast_check: "Unit tests of entrance_fronts small-piece rows and raised ground on flat, slope, cliff-edge and water-edge fixtures; tests/test_entrance_no_foot.py"
deep_check: "After the landing bake on the test machine: entrances_smoke, placement_contract_smoke, rules_build_smoke R2, cave_mouths_smoke, and a census of pieces with a rock foot before and after"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "57018b20d81e 2026-12-28"
landed_work: "d67747a9cbe6"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1304 — Bake rows for the small way-in pieces and ground under stands:room seats; the game draws them with no rock foot (FIX.538 part)
## Goal and scope

Request: the user, 2026-11-15, of the rock plinth (FIX.538): "This rock plinth, when is it added? Can we get rid of it and sit the
object properly instead during bake?" and "I guess we need to add a ticket to remove the plinth code". Split out of FIX.538 by
Laptop stabilization, 2026-12-20: houses, huts and towers seated from a hand `model` go to the House Kit (FIX.1293); this ticket keeps
the rest.

Outcome: the bake gives every remaining small way-in piece a seat row and lays the land under it, and raises the ground under the
hand `stands: room` seats; then the game's rock foot is deleted for these kinds. The pieces:
- waymarks, thickets and other small markers stood by `ModelFooting.to_side()` / `at_side()` and seated LEVEL by `ModelFooting.seat()`,
  which still ends in `ModelFooting.add_foot()` where the land falls away more than `Placement.FOOT_LEAST`;
- cave knobs (`CaveMouth.KNOB`, a mouth with no seat in mouth_seats.json): `ModelFooting.knob_on_land()` stands the knob at its land
  and calls `add_foot()` where the land falls away behind or beside it;
- the hand `stands: room` seats, footed by `LocalSpaceRoot.build_foot()`: 12541023 north, 5213486 east (hall-of-heroes, 87 E),
  13164186 west (16444 W, MAPEDIT.320), 13715119 west (the East Gate of Moria, 16292 W), 16490480 east, 15022359 north (Way Station
  of Tower Hills 113722, MAPEDIT.228), and the temple on the hill of Among the Ruins (5705 north, the user 2026-12-10). The hand chose
  the floor (ADR 0216: a rule never drops a hand's model), so the bake raises the land under the seat to that floor; the model never moves.

Exclusions: houses, huts, towers, chapels, gates and doors seated from a hand `model` or otherwise without a BuildingFront row (FIX.1293,
House Kit session 01a290a3, told 2026-12-20); way-in entrance models (already foot-free, B3 step 2c, 385efa436f); settlements and draped
markers (already drape, no foot).
Depends on: none. FIX.1293 removes the foot for the house kinds; FIX.538 closes when both are done.
Constraints: AGENTS.md principle 1 (one writer: no game foot beside a bake seat); ADR 0100 (every way in seated by the ladder, the
warning list to zero); ADR 0216 (a hand's model is never dropped by a rule); ADR 0132 (mouth seat limits hard). Workers do not bake
(ADR 0140): code and unit tests in the branch, the landing package bakes.

Fact and owner: `wayin.model` — bake/planes/entrance_fronts.py (open). Extend that writer to the small pieces (rows in mouth_seats.json
`buildings`, as building_fronts.py's seat code writes them) instead of adding a second writer. The ground raised under a stands:room
seat needs a row (new: `wayin.stands_ground`, owner the land stage that already levels under building fronts) if `tools/facts.py who`
finds none.

## Acceptance

- Rule test (any correct map): no small way-in piece and no stands:room model of the world floats over its land by more than
  `Placement.FOOT_LEAST` and none is sunk past its door's floor; asserted from the bake's rows and land, not from a list of rooms.
- Every small way-in piece from the open land has a row in mouth_seats.json or a line in the entrance warning list
  (tools/entrance_report.py); none passes silently.
- `ModelFooting.knob_on_land()` and `ModelFooting.seat()` call no `add_foot()` for these kinds, `LocalSpaceRoot.build_foot()` is deleted,
  and tests/test_entrance_no_foot.py forbids them (ratchet 0 for these kinds; the house kinds reach 0 under FIX.1293).
- Unchanged: bake-stood building fronts, way-in models, settlements and draped markers seat as before; the hand seats keep their floor.

## Validation

Fast: python unit tests of the new entrance_fronts rows and the raised ground on fixtures (flat, slope, cliff edge, water edge);
tests/test_entrance_no_foot.py.
Deep (test machine, after the landing bake): entrances_smoke, placement_contract_smoke, rules_build_smoke (R2), cave_mouths_smoke,
path_marker_drape_smoke; a census of pieces carrying a `Placement.FOOT` piece before and after (the list FIX.538 could not take on the laptop).
Capture rooms: 5705 87 16444 16292 113722

## Decisions and evidence

- Laptop stabilization, 2026-12-20: option 2 (bake rows first); hand-model houses to FIX.1293; this ticket for waymarks, knobs and
  stands:room. Too large for one job: a bake stage, a land edit and the game's reader.
- Code found 2026-12-20: add_foot() at the end of ModelFooting.seat() (guard: not stood, not entrance, not settled, not cut, not grounded)
  and in knob_on_land(); build_foot() in LocalSpaceRoot for `stands: room` seated records.

## Handoff / resume

Updated: 2026-12-20 CET
Commit: none (ticket only)
Implemented: nothing.
Validation: none.
Next action: take the census on the test machine (list every world portal icon with a Placement.FOOT piece, by kind), then design the rows in entrance_fronts.py.
Blockers / unverified: the census (the laptop cannot load the full map).

## Census and slice 2026-12-25 (Bugfixing)

84 world pieces carry a foot on main 56b35d0fab: cave knobs 16, waymarks 11, thickets 7 (this ticket); shaft heads 15, stair heads 7 (FIX.1710); huts 9, other cave pieces 8, hand models and settlements 10, one house (not this ticket). Slice 1: bake rows and pads for waymarks and thickets, and LocalSpaceRoot.build_foot() deleted (it draws nothing). Slice 2: the knobs, in mouth_land. Findings: <storage>/topics/bugfixing-1224b/1304-findings.md

## Independent review 2026-12-25 · c8a2a27763ec · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: c8a2a27763ec
- verdict: land
- check: entrances_smoke
- remaining: the 16 cave knobs and the 22 shaft and stair heads (FIX.1710)
- source: storage/topics/bugfixing-1224b/review-independent-1304.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Bugfixing 12-25: slice 1B, waymarks and thickets

Reviewed LAND at c8a2a27763, merged in fix/bugfixing-joint-1225d. Needs a bake: everything that reads height_fine.bin or mouth_seats.json (step 7 on, the 8 family, the verifies), not only 3 5 7 7s; branch and bake land together, entrances_smoke is red (8464 north) until baked. Open question from the review: 27 pieces stand at secret sides, 16 of them with a pad; the piece is hidden until found, the cut land is not. Pictures after the bake: 111481 S, 112783 S, 111371 E and 107256 N (both also with Discovery on, not found), 6978 S, 18274 E, 8464 N, 109115 E, 16749 N, 12742 N.

## Independent review 2026-12-25 · 4a5faab44a1b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4a5faab44a1b
- verdict: land
- check: test_small_seats.py
- remaining: landing gate on this SHA; after the bake a front picture of 106628 east (opening may be half shut)
- source: storage/topics/bugfixing-1224b/review-independent-1304d.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26, Bugfixing, pictures on main d8e79d7a0e (storage/rented/results/main-1226-024312-726413/pics): the rock mouths at 8464 east, 106628, 115326, 120319, 113099, 119025, 112226 and 119310 stand on the ground without a plinth. The hand stands:room seats named in the ticket were not in this set.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
