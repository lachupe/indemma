---
id: "FIX.1895"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no stretch of water rises along its course in the whole-map count; the stream at 118797 falls all the way after the bake"}
topic_plan: "self"
fast_check: "python3 tests/test_water_direction.py"
deep_check: "python3 tools/uphill_water.py on the next kept bake"
track: "Bugfixing"
landed: "38acdce06fd4 2027-01-01"
landed_work: "dbb70b0db303"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing laptop", "a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0", "session fix-1895-1890"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Gemini Neon", "day": "2026-12-31", "sha": "dbb70b0db3", "verdict": "land", "check": ["test_river_valley.py"], "remaining": "After-bake counts (dry rooms raised, unmet story pairs, steep walks) are not yet taken.", "source": "<storage>/topics/bugfixing-1230/reviews/review-370.md", "landed": "38acdce06fd4 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
stage: "live"
stage_note: "Missing to close: the rest of the work: After-bake counts (dry rooms raised, unmet story pairs, steep walks) are not yet taken. \u00b7 planned: scenario \u00b7 no stretch of water rises along its course in the whole-map count; the stream at 118797 falls all the way after the bake"
---

# FIX.1895 — Water runs uphill where no flow fact says which way it goes, the stream at 118794 by 5.9
## Goal and scope

Request: the orchestrating session, 2026-12-26, after the climb from 118795 to 118794 was found under FIX.1845: "water that climbs 5.9 from 118795 (17.05) to 118794 (22.98) is a fault on any reading"; count the whole map and file it. Not words of the user.
Outcome: water nowhere rises along its course. Every stretch of water gets a direction (from the map's flow facts, or from the words where there is none) before any pass lets a level down, and the passes follow that direction instead of reading the higher room as upstream. Rivers come down, banks are not raised into aqueducts. Excluded: hand heights set room by room.
Depends on: nothing. FIX.1845's build of the stream at 118814 depends on this ticket: it needs a direction for that stream.
Constraints: ADR 0033 (the user: "If we only raise the banks, we will get aqueduct style rooms surrounding rivers. Rivers must be dropped, where they overflow."); ADR 0050 (water levels are carved first).

Fact and owner: to be named at pickup (`tools/facts.py who bake/land/bank_levels.py`); the flow direction of water with no FLOW exit has no owner today: "new: water.direction".

## Acceptance

- The whole map is counted by one written rule, before and after: water rooms within 0.3 of each other as one stretch, a stretch with 2 or more water neighbours outside it, all higher by more than 0.3. Each one left is named as a real end of water or with its cause.
- By the words the stream 118770, 118771, 118772, 118797, 118795, 118794, 118798, 118819, 118820, 118787 falls all the way, with no fall that no words name.
- The pairs with a FLOW fact still rise nowhere by more than 0.3.
- A rule test on a made-up stream with no FLOW exit is red before and green after.

## Validation

A rule test on a made-up map, then the count over the whole map. Visual: the stream at 118797 after the bake that builds it.

## Decisions and evidence

Kept bake 20261226-023043, read only, 2026-12-26:

| Count | Value |
|---|---|
| FLOW pairs rising by more than 0.3, before the plane solve and after | 0 of 989 |
| Water exit pairs with no flow fact | 1265 of 2258 |
| Stretches water must climb out of by more than 0.3, final levels | 61 (48 with no flow fact) |
| Of those, climbing out by more than 1 | 18 |
| Of the 61, already there at entry to the plane solve | 57 (3 made after it, 1 deepened) |

The 61 is a lower bound and some may be real ends of water.

Cause: where there is no flow fact, `bank_levels()` (`orig[n] <= orig[k]`) and `step_rivers()` (`level[b] > level[a]`) read the higher room as upstream, so a rise that is already there is never seen.

The stream of 118771: levels entering the plane solve 27.59 25.19 22.80 20.39 20.39 22.98 18.19 17.88 17.88 16.64 (climbs 2.6 at 118794). Final 118797 and 118795 are 17.05, so it climbs 5.9: `step_rivers()` put 118797 0.1 under its land neighbour 118814 (solved floor 17.16), took 118795 along as joined at the same level, and left 118794 as upstream because it was higher.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Count and cause, 2026-12-26 (kept bake 20261226-023043, read only)

Fault: the map's water climbs along its course. 'The water never rises downstream' holds on the 989 FLOW pairs (0 rise by more than 0.3, before the plane solve and after). 1265 of 2258 water exit pairs have no flow fact; there every pass reads the higher room as upstream (bank_levels(): orig[n] <= orig[k]; step_rivers(): level[b] > level[a]), so a rise that is already there is never seen. Count, a lower bound that needs no direction (water rooms within 0.3 as one stretch, with 2 or more water neighbours outside it, all higher by more than 0.3): 61 stretches in the final levels, 48 with no flow fact, 18 climbing out by more than 1. Some may be real ends of water. 57 stand at entry to the plane solve, 3 are made after it, 1 is deepened by it. The stream of 118771: by the words it runs 118770, 118771, 118772, 118797, 118795, 118794, 118798, 118819, 118820, 118787. Levels entering the plane solve: 27.59 25.19 22.80 20.39 20.39 22.98 18.19 17.88 17.88 16.64 (already climbs 2.6 at 118794). Final: 118797 and 118795 are 17.05, so it climbs 5.9. step_rivers() put 118797 0.1 under its land neighbour 118814 (solved floor 17.16), took 118795 along as joined at the same level, and left 118794 as 'upstream' because it was higher.

## Banks that do not rise to it, 2026-12-26 (FIX.1842's cure)

The plane solve raises no bank to a water that stands over a stretch with no FLOW exit saying it feeds it (room_planes.water_over_low_spots(), fact water.over_low_spot). On the kept bake: 125 water rooms, 416 bank rows of 348 dry rooms, among them 118799 at 118794. This costs 11 of 36 rooms FIX.1842 would cure: 100982, 118799, 14024, 14066, 14546, 14604, 14608, 14612, 14899, 16310, 16380. Both sides of a low spot yield, the true upstream one too, because nothing says which is which: with a direction for these stretches, only the wrong side yields.

## Left for the height solve (5h), 2026-12-26, replay at 211376cc62

These counts are a replay of the step and cut on the kept bake 20261226-023043; the second bank round was not re-run. Run tools/uphill_water.py and tools/low_banks.py on the next real bake (wanted about 52 stretches, 17 over 1; before 59 and 19). 22 stretches, 169 rooms, are left as they stand. They are the input for step 5h; the ticket stays open for them and for the stretches with no direction at all. - land climbs too | 11 rooms | The Water | 2654 2655 2656 2659 2660 2661 2662 2663 2665 2666 2667 - land climbs too | 20 rooms | River Brandywine | 3025 3037 3038 3039 3040 3041 3042 3046 3047 3048 3049 3050 3051 3052 3053 3054 3055 3056 3057 3058 - a walked step, order or guarantee | 9 rooms | The Mitheithel | 5524 5525 5526 5529 5530 5531 5537 5538 5775 - land climbs too | 9 rooms | A Meandering Waterway | 6323 6325 6326 6327 6328 6329 6330 6334 6335 - a walked step, order or guarantee | 31 rooms | On a Rocky River | 11243 11244 11245 11246 11247 11248 11249 11250 11251 11252 11253 11254 11255 11256 11257 11258 11259 11260 11261 11264 11267 11268 11270 11271 11272 11273 11274 11275 11476 12034 99290 - land climbs too | 1 rooms | Small Stream | 12530 - land climbs too | 5 rooms | River Glanduin | 12737 12738 12739 12740 12741 - a walked step, order or guarantee | 9 rooms | Ford in the River Glanduin | 13440 13441 13443 13444 13445 13446 13447 13448 103384 - land climbs too | 5 rooms | Brook through the Grasslands | 13816 13819 13831 13832 13849 - a walked step, order or guarantee | 9 rooms | Ford at a Forest Trail | 13919 13955 13956 13998 14004 14005 14006 14007 14008 - a walked step, order or guarantee | 2 rooms | Streambend next to the Forest | 13994 13995 - a walked step, order or guarantee | 2 rooms | Expanding Rivulet | 14013 14014 - a walked step, order or guarantee | 15 rooms | Sirannon Riverbed | 14621 14622 14627 14661 14662 14663 14707 14708 14721 14889 14944 14947 14950 14953 101288 - land climbs too | 1 rooms | Bend in the Riverbed | 14625 - land climbs too | 1 rooms | Tributary of the Sirannon | 14682 - a walked step, order or guarantee | 9 rooms | A Stream by the Hills | 15655 15656 15657 15658 15659 15660 15661 15714 97259 - land climbs too | 3 rooms | A Growing Stream | 16398 16401 16413 - a walked step, order or guarantee | 8 rooms | Celebrant | 21450 21451 21452 21453 21454 21455 21456 21457 - a walked step, order or guarantee | 2 rooms | A Marshy Slope | 101610 101611 - a walked step, order or guarantee | 10 rooms | Shallow Ford | 116988 118821 118822 118824 118825 118826 118827 118828 118829 118830 - a walked step, order or guarantee | 5 rooms | Bend in the Stream | 118787 118794 118798 118819 118820 - a walked step, order or guarantee | 2 rooms | Narrow River in the Mountains | 119089 119090 The ticket's stream 118787 118794 118798 118819 118820 is one of them: walkers step from 118793 (Mixed Ground, 22.98) onto 118794, so water let down to 17.0 makes a 5.98 drop on that exit. Also for 5h, from FIX.1890: at 18518 east, 118771 east and 16463 east the water stands more than 3 over the land and no words name rock there.

## After the review of e35ffc3ac7: 8efe1fa9c6 (replaces the list above)

The review held e35ffc3ac7: a hand-kept room below a lowered one got a new rise; the cut knew only story orders, guarantees and walked sides; a loop of FLOW flags could hang it. 8efe1fa9c6 takes the solve's own orders and word rises, lets no step begin to rise, and refuses a flagged loop. Replay (not a full solve): uphill stretches 59 to 52 (over 1: 19 to 17), 29 water rooms move, max 2.37, no new steep exit, no guarantee or reading order broken. The replay has the reading orders, guarantees and walked sides only, not the solve's other rows, so the real bake may leave more. 23 stretches, 180 rooms, are left: - land climbs too | 11 rooms | The Water | 2654 2655 2656 2659 2660 2661 2662 2663 2665 2666 2667 - land climbs too | 20 rooms | River Brandywine | 3025 3037 3038 3039 3040 3041 3042 3046 3047 3048 3049 3050 3051 3052 3053 3054 3055 3056 3057 3058 - a walked step, order or guarantee | 9 rooms | The Mitheithel | 5524 5525 5526 5529 5530 5531 5537 5538 5775 - land climbs too | 9 rooms | A Meandering Waterway | 6323 6325 6326 6327 6328 6329 6330 6334 6335 - land climbs too | 11 rooms | Bend in the River | 7182 7183 7184 7185 7186 7187 7188 7189 7190 7191 7192 - a walked step, order or guarantee | 31 rooms | On a Rocky River | 11243 11244 11245 11246 11247 11248 11249 11250 11251 11252 11253 11254 11255 11256 11257 11258 11259 11260 11261 11264 11267 11268 11270 11271 11272 11273 11274 11275 11476 12034 99290 - land climbs too | 1 rooms | Small Stream | 12530 - land climbs too | 5 rooms | River Glanduin | 12737 12738 12739 12740 12741 - a walked step, order or guarantee | 9 rooms | Ford in the River Glanduin | 13440 13441 13443 13444 13445 13446 13447 13448 103384 - land climbs too | 5 rooms | Brook through the Grasslands | 13816 13819 13831 13832 13849 - a walked step, order or guarantee | 9 rooms | Ford at a Forest Trail | 13919 13955 13956 13998 14004 14005 14006 14007 14008 - a walked step, order or guarantee | 2 rooms | Streambend next to the Forest | 13994 13995 - a walked step, order or guarantee | 2 rooms | Expanding Rivulet | 14013 14014 - a walked step, order or guarantee | 15 rooms | Sirannon Riverbed | 14621 14622 14627 14661 14662 14663 14707 14708 14721 14889 14944 14947 14950 14953 101288 - land climbs too | 1 rooms | Bend in the Riverbed | 14625 - land climbs too | 1 rooms | Tributary of the Sirannon | 14682 - a walked step, order or guarantee | 9 rooms | A Stream by the Hills | 15655 15656 15657 15658 15659 15660 15661 15714 97259 - land climbs too | 3 rooms | A Growing Stream | 16398 16401 16413 - a walked step, order or guarantee | 8 rooms | Celebrant | 21450 21451 21452 21453 21454 21455 21456 21457 - a walked step, order or guarantee | 2 rooms | A Marshy Slope | 101610 101611 - a walked step, order or guarantee | 10 rooms | Shallow Ford | 116988 118821 118822 118824 118825 118826 118827 118828 118829 118830 - a walked step, order or guarantee | 5 rooms | Bend in the Stream | 118787 118794 118798 118819 118820 - a walked step, order or guarantee | 2 rooms | Narrow River in the Mountains | 119089 119090 Still open in this ticket, from the review: (a) bake/land/water_levels.py calls room_reaches() without the course, so the fine stage's floors and the water stage can differ in which reaches they let down (not changed: it feeds the height solve); (b) step_rivers() still takes the higher room as upstream and cut_course() repairs after it (bake rule 5.10); (c) steps between water rooms with no direction can grow (13 on the kept bake, e.g. 101611/101617 0.14 to 0.74).

## Independent review 2026-12-26 · b2c037ded2c5 · independent subagent a0daa882

- reviewer: independent subagent a0daa882
- model: claude-opus
- day: 2026-12-26
- sha: b2c037ded2c5
- verdict: land
- check: test_water_direction.py
- remaining: Part only, no Fixes line. Left: 23 uphill stretches (180 rooms) by the replay; water_levels.py calls room_reaches() without the course; step_rivers() still takes the higher room as upstream (rule 5.10); steps of unknown direction can grow (13); course_left and course_refused have no reader outside tests; a dropped looping flag is not listed. Whole-map counts are a replay, not a solve.
- source: Three HOLDs (e35ffc3ac7: a hand-kept room got a new rise, the cut knew only some holds, a flag loop could hang; 8efe1fa9c6: up/down steps with both ends held were not held; 4f6540551d: two wrong tests), then LAND as a part at b2c037ded2 on a green run: 7 test files passed; landing gate red only on the two known from 1226d (props_smoke 7 trees_1119, test_look_ahead 9).
- recorded_by: a56baaac-bcaf-4ac6-850e-4e4f6c8c03c0

## Counted after nb3 (main e741f3eda2, 2026-12-27)

Pairs with a FLOW fact that rise: 0. Stretches that must climb: 54 (61 before), 15 of them by more than 1. The acceptance asks for a cause beside each one left; that is not done. Open part, nobody on it. Log arch storage/rented/after-nb3-uphill_water.log.

## Note 2026-12-31

31 Dec, measured on main 96c9af9449: still so: 54 uphill stretches, 16 over 1, worst 5.64; step 5h calls room_reaches() without a course. Detail: storage/topics/bugfixing-1230/w12-water.md.

## W13 measurement 2026-12-31

W13 31 Dec (measured on main's final levels, nothing built): planes step_rivers()/cut_course() on water rooms is overwritten by water_verdict.levels() (reach level wins), so the course let-down never reaches the final water; 51 course pairs still rise, 17 unheld and not in course_left (118795->118794). Letting water down along the course by rule: uphill 54->31 but 22 walked land-water exits newly over 4.6 and Sirannon down 14 units although the direction is right by the words (the source 14954 stands low). With diagonals and no cap: low rooms 77->19, 48 such exits. Needs a decision before a build. Detail: storage/topics/bugfixing-1230/w13/w13-findings.md.

## Note 2026-12-31

31 Dec: counted again on main (storage/topics/bugfixing-1230/o5-water/water-state.md); plan in two steps (PLAN.md there), reviewed. Step A (one direction, one level, let-down last) is being built on fix/water-one-level-0101. Step B (wider bank, land follows the river) waits for the user's answer.

## Note 2026-12-31

31 Dec: step A on fix/water-one-level-0101 @ d8e4f71b95, review 368 LAND. Levels only: uphill stretches 54 to 49, rising course pairs 51 to 43. The rest waits for step B on the same branch (the user's rule of 2026-12-31, noted on FIX.1845); both ride in one bake after the shared one.

## Note 2026-12-31

31 Dec: step B (the user's rule) is built on fix/water-one-level-0101 @ dbb70b0db3, in review 370. Levels only, no solve run: dry rooms under water beside them 77 to 17, uphill stretches 54 to 47, 131 water rooms move, 18 by more than 3. What stays: the Sirannon. Its source 14954 is not low (map 12.2, solved 11.65); a height solve lifts the middle of the river (14950 to 14707) to 18 to 25.5 with a map value of 11 to 16. Which pass lifts it needs a run with snapshots; the cure is in that solve, not in the water.

## Independent review 2026-12-31 · dbb70b0db3 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Gemini Neon
- day: 2026-12-31
- sha: dbb70b0db3
- verdict: land
- check: test_river_valley.py
- remaining: After-bake counts (dry rooms raised, unmet story pairs, steep walks) are not yet taken.
- source: <storage>/topics/bugfixing-1230/reviews/review-370.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
