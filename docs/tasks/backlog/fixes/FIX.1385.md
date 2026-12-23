---
id: "FIX.1385"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "FIX.1385: a hill in a room's name lifts the room"
verification: {"measurement": "before/after floor solve of all rooms: 120824 has no lift and stands above 120823 and 120825 by a walked step"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_land_compile tests.test_land_reading_first tests.test_crest_compile"
deep_check: "none: the before/after solve of all rooms covers the real map"
stage: "handed-over"
branch: "fix/1385-beside-a-hill-1223@ede953d5e6"
worktree: "happy-chaum-46033a"
stage_note: "Replaces the withdrawn dde5120e61. Stands on FIX.1347's cured tip 4350ccc8f3, so it lands with or after that; needs that bake, with branch A (mapedit/me1223-a-land-water). Gate on ede953d5e6 RED only on room_windows_smoke, the three known walls of FIX.1551, the same three as on 4350ccc8f3; 132 Python modules, 10 of 11 Godot tests and RealMap pass; handover_check refuses for that red alone. Review LAND at ede953d5e6. After the bake look at 120824 from the south and at the rooms of FIX.1584."
assignment: {"session": "d0f1cc0d-f01c-47e5-88c2-500c15d4c1bf", "name": "FIX.1385: a hill in a room's name lifts the room", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "happy-chaum-46033a", "branch": "fix/1385-beside-a-hill-1223@ede953d5e6", "started": "2026-12-23T20:37:20Z"}
implementers: ["FIX.1385: a hill in a room's name lifts the room", "FIX.1385: rooms beside a hill", "d0f1cc0d-f01c-47e5-88c2-500c15d4c1bf"]
review: {"reviewer": "Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)", "model": "opus", "day": "2026-12-23", "sha": "ede953d5e618", "verdict": "land", "check": ["test_land_compile.py"], "source": "subagent report to session FIX.1385, 2026-12-23: LAND for ede953d5e6, subject to its gate; restored after a pickup cleared the field", "topic": {}, "recorded_by": "unregistered"}
---

# FIX.1385 — A room whose name only mentions a hill is lifted as the hill itself
## Goal and scope

Request, the user's words:

- MAPEDIT.598, 2026-11-12, 120824 Path along Some Hills:
  > This trail apparently was misread. this path goes along hills, its is not the hill itself. hills are apparently to the north. south is some ancient wall. same in the room east, about the same in the room south

Outcome:

A name that puts the room beside a hill does not make it one. Consider a hand key for the single case.

Area: land / words. Priority: 51 rooms with such names have a hill lift.

### Symptom

120824 Path along Some Hills has a hill lift of 8.696 and stands at 20.77; the valley north of it is at 17.28. 51 lifted rooms have a name with along, foot of, below or between hills. Some of them may be right.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the lift of 120824.
- Read: `name_facts()` in `bake/shared/lexicon.py` matches the hill word anywhere in a name, and `members_of()` in `bake/surface/land_hills.py` takes it as membership. There is a hand key against a canyon and a crest, none against a hill.

## Acceptance

- Made-up case: "Path along Some Hills" gets no lift. "Top of a Hill" keeps it.
- 120824 has no lift and leads gently down to the east and south.
- The 51 rooms are listed with their answer.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
mapedit598:120824:orbit:0:0.6:40
```

## Decisions and evidence

- Map edits: MAPEDIT.598
- FIX.798 (land follows the words; needs its picture).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Result 2026-12-23

Cause, proven: two halves. The name rule took a hill word anywhere in a name, and 120824's own land reading says hillside (0.7), so the rule alone would have left it a hill. Mended: a placing word before the first hill word leaves the hill out of the name (landform_words.json hill_beside); not_hill rows NH.1 to NH.8 in land_hand.json for rooms whose reading or name is wrong; such a room is low ground to its neighbours. Solved before (240a21927b) and after (5c5d819a15), all 27604 rooms: 120824 22.3 to 14.6, lift 8.7 to 0, east 120823 14.3, south 120825 13.5, valley north 18.0. 684 rooms move more than 0.3 (391 up, 293 down), each with a reason. List of 51: 24 off by the rule, 7 by hand, 19 stay; this bake has 50, the 51st is probably 4956 The Foot of Weathertop (a guess). Files on the test machine: storage/topics/stabilize-1223/hills-1385/ (README.md, rooms-51.md, moves-over-0.3.tsv, floors-all.tsv). Not shown: final floors, sides, pictures. After the bake look at 120824 (its text has steep banks north and west), 101724 to 101755, 556. MAPEDIT.598 is this request's map ticket: it waits for the bake with this fix. Side pieces: FIX.1576.

## List of 51 and final floors, 2026-12-23

Final tip 84fd77540f, solved again after the review's two corrections (113593 stays, 118185 leaves): 120824 14.6, no lift; 120823 14.3; 120825 13.5; 684 of 27604 rooms move more than 0.3 (392 up, 292 down), each with a reason. Off by a hand row (8): 4920, 7321, 21662, 118185, 21638, 120824, 118382, 113990; Stay on the hill (20): 20976, 118263, 118659, 13870, 5521, 18445, 113587, 113593, 16014, 16016, 120449, 105515, 120801, 117279, 112951, 120274, 121005, 20472, 119096, 4956; Off the hill by the name rule (23): 118856, 116701, 97468, 110301, 556, 16371, 110596, 111517, 113850, 6946, 7320, 121445, 117332, 1044, 116707, 116697, 120802, 161, 162, 110526, 6646, 117284, 120605. 4956 is the probable 51st, a guess: no hill word in its name. A name beside a hill still counts where the room reads as the top of a cliff or a plateau (113593, 116902, 120279). Odd steps left for the bake: FIX.1584.

## Independent review 2026-12-23 · 84fd77540f97 · Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)

- reviewer: Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)
- model: opus
- day: 2026-12-23
- sha: 84fd77540f97
- verdict: land
- check: test_land_compile.py
- remaining: pictures after the bake; odd steps FIX.1584; side pieces FIX.1576
- source: subagent report to session FIX.1385, 2026-12-23: LAND for 84fd77540f; proving test Hills.test_a_name_beside_a_hill_counts_on_the_top_of_high_ground
- recorded_by: d0f1cc0d-f01c-47e5-88c2-500c15d4c1bf

## Independent review 2026-12-23 · 84fd77540f97 · Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)

- reviewer: Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)
- model: opus
- day: 2026-12-23
- sha: 84fd77540f97
- verdict: land
- check: test_land_compile.py
- source: subagent report to session FIX.1385, 2026-12-23: LAND for 84fd77540f; proving test Hills.test_a_name_beside_a_hill_counts_on_the_top_of_high_ground; follow-ups are tickets of their own, FIX.1584 and FIX.1576
- recorded_by: d0f1cc0d-f01c-47e5-88c2-500c15d4c1bf

## Independent review 2026-12-23 · dde5120e610a · Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)

- reviewer: Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)
- model: opus
- day: 2026-12-23
- sha: dde5120e610a
- verdict: land
- check: test_land_compile.py
- source: subagent report to session FIX.1385, 2026-12-23: LAND for dde5120e61 (84fd77540f plus two blank lines in a test); proving test Hills.test_a_name_beside_a_hill_counts_on_the_top_of_high_ground; follow-ups are FIX.1584 and FIX.1576
- recorded_by: d0f1cc0d-f01c-47e5-88c2-500c15d4c1bf

## Hand-over withdrawn, 2026-12-23

The lead withdrew the PLEASE LAND of dde5120e61. Bake (message 24af108cce26): the base 240a21927b is dead, it stops at step 5h and bends the whole map (17054 floors). So every before/after floor noted above (120824 14.6, the 684 moves, the odd steps of FIX.1584) was solved on a bent base and is not reliable as a number. The rule, the hand rows, the list of 51 and the code review do not depend on the base. Next: when FIX.1347's cured tip merge/water-1347-on-bake153-1223 (4350ccc8f3 or its successor) has a green gate and a review, merge it in, solve before and after once on it, check 120824 and 113593, 118185, 120279, 101725/101726, 21636, have the new table reviewed, gate, hand over again.

## Solved again on the cured base, 2026-12-23

Now fix/1385-beside-a-hill-1223 @ ede953d5e6, with FIX.1347's cured tip 4350ccc8f3 merged in. Before 4350ccc8f3, after ede953d5e6: 120824 22.3 to 14.6, no lift; 120823 14.3; 120825 13.5; 684 of 27604 rooms move more than 0.3 (392 up, 292 down), none unexplained. The before equals FIX.1347's own whole-map floors on that tip in all 20609 comparable rooms (to 0.0005). The withdrawn floors were not bent after all: their inputs were older than the seven dry rooms, so nothing was dried; the numbers noted above, and FIX.1584 and MAPEDIT.598, stand. Room 7658 needs no workaround any more.

## Independent review 2026-12-23 · ede953d5e618 · Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)

- reviewer: Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)
- model: opus
- day: 2026-12-23
- sha: ede953d5e618
- verdict: land
- check: test_land_compile.py
- source: subagent report to session FIX.1385, 2026-12-23: LAND for ede953d5e6, subject to its gate; merge and new tables read; proving test Hills.test_a_name_beside_a_hill_counts_on_the_top_of_high_ground; follow-ups are FIX.1584 and FIX.1576
- recorded_by: d0f1cc0d-f01c-47e5-88c2-500c15d4c1bf

## Independent review 2026-12-23 · ede953d5e618 · Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)

- reviewer: Independent review of FIX.1385 (indemma-reviewer a8822681450f163f1)
- model: opus
- day: 2026-12-23
- sha: ede953d5e618
- verdict: land
- check: test_land_compile.py
- source: subagent report to session FIX.1385, 2026-12-23: LAND for ede953d5e6, subject to its gate; restored after a pickup cleared the field
- recorded_by: unregistered
