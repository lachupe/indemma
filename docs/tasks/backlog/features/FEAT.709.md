---
id: "FEAT.709"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Tests role: wrap up and land"
verification: {"test": "tests/test_verify_pieces.py and tests/test_bake_recipe.py: a planted red in each stage stops the bake at that step, and step 10 fails on a missing or stale earlier verdict"}
worker_size: "large"
topic_plan: "docs/plan/bake-track.md"
fast_check: "python3 -m unittest tests.test_verify_pieces tests.test_bake_recipe"
deep_check: "the next bake package's log: every stage ran, seconds per stage"
implementers: ["819225f0-1274-4b78-b599-2859edf6bafd", "Tests", "Tests role: wrap up and land", "fea6116c-d17f-5648-b5c1-8cdff82eab75"]
stage: "handed-over"
branch: "feat/709-after-cuts-1222@bfa1af6bb8c8cbbfdcad99166067116abebc5a87"
worktree: "tests-role-0992ac"
stage_note: "Gate 36 of 37, the one red is FIX.1527 (needs this bake). Rehearsal passed on 683a23f736. After the bake: seconds of 3y, 7y, 7sy, 7ky, 8y. Small gap: no test covers asked_present returning None when no check ran (bake/verification/checks.py)."
assignment: {"session": "819225f0-1274-4b78-b599-2859edf6bafd", "name": "Tests role: wrap up and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "tests-role-0992ac", "branch": "feat/709-after-cuts-1222@bfa1af6bb8c8cbbfdcad99166067116abebc5a87", "started": "2026-12-22T23:16:12Z"}
---

# FEAT.709 — Bake checks for rooms before the land (3y) and for pieces before the far levels (8y), and the game reads a release before it is placed (10g)
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... Since bake does so much - does it make sense to test more in a prebake? ... Optimize, retire, find uncovered places (check bugreports from before)". Found by that review.
Outcome: step 7y already judges the land before the later steps. Two more borders: rooms after step 3r, before the 36 minutes of step 5; and pieces (sides, ways, caves, ground owners) after 8x, before the far levels and room tiles. Last, a read-only pool of Godot tests opens the fresh release before step 11 places it.
Depends on: branch tools/test-review-1221 (step 7y, the staged verdicts in `bake/verification/`, the `# world: readonly` pool).
Constraints: ADR 0149 (a rule check may stop, a count never does), ADR 0421 (fix forward), ADR 0328 (Python transformers make the facts, the game reads them): no GDScript rule is ported to Python as a second owner.

Fact and owner: none new; each check reads the row its fact's owner wrote

## Acceptance

- A red room check stops the bake before step 5; a red side check right after step 7s, every other red piece check before the first Godot step.
- Step 10 reads all earlier verdicts back; a missing or stale verdict fails.
- Each check stands in exactly one stage, and a test holds that.
- The read-only pool runs on the release folder, not on data/world; red keeps the release from being placed.
- The piece check holds that every door has its wall, frame and leaf, and that every lid, arch, curtain, window and marker stands on a support (130 tickets on record are of this kind).
- The added time of all stages on an unchanged world is in the package log and under two minutes.

## Validation

`tests/test_verify_pieces.py` and `tests/test_bake_recipe.py` with a planted red per stage; the next bake package's log. Test only, no picture: nothing changes in the game.

## Decisions and evidence

The bake study of 2026-12-21 (storage/bake-review-1221/STUDY.md part 5, G) wants the sides judged right after step 7s, not only after 8x: a red side then costs no caves, ways or layout. So the pieces' checks split: sides after 7s, caves after 7k, what needs the final ways and layout after 8x. Step 7y must stay behind the last land write when step 7's second land pass goes; the Bake session moves it in that change (board 985ab3e06d43, 2026-12-22).

Adviser's proposal, storage/test-review-1221/ADVICE.md sections 2 and 7. It would run on after a red land check to collect every red; the review keeps the stop, since the land fix redoes the later steps.

Order of work, Tests, 2026-12-22: first the rooms' checks before step 5 and the sides' checks after 7s, the caves' after 7k, the rest after 8x. The pool that opens the release in Godot before step 11 (10g) comes apart and waits for the user: it would start Godot in the bake once more. New rules for doors, lids and supports only report until the user has seen what they find.

Built 2026-12-22 on feat/709-earlier-checks-1222: steps 3y (doors' secrets), 7sy (sides), 7ky (caves), 8y (ways, hand receipts, layout), beside 7y and 10; one table `STAGES` in `bake/verification/checks.py`. Rehearsal: the first run stopped at 7ky (read found.json undeclared), the second passed (34 steps, 4 runs, 537 s). Fresh review: LAND AFTER FIXES. Its blocker is older than this ticket (step 7y, FIX.1403): a found.json refreshed without a change of its view failed every land verdict at step 10; repaired on fix/1403-verdict-readback-1222 @ 1f5cc5d714, with `release.sh --no-verify` stopping at step 9. Both are merged here.
Tests' decision, 2026-12-22: the limits per reason of unlisted sides (report only since 2026-11-15) become one reported number, `side_left`, at their sum of 75. The shipped world stands over the old limits (aloft_unlaid 46, indoor_body 3, emptied 1), so it warns.
Not in this branch: 10g (the user decides); arches, curtains, windows and markers on a support, which needs a row per laid piece naming its carrier, written by 7s and 8w; checks of 3l and 3r, for which no rule was found that step 3 does not refuse itself. `python3 -m bake.tools.verify DIR` without a stage judges the doors' secrets of the checkout's store, not of DIR.

Final state, 2026-12-22 08:15: rebuilt on the Bake session's stack (tmp/bake-next6-1222 @ 26d2e7e124). Second fresh review: LAND, no blocker; its two points are repaired (a cold start at step 10 keeps the earlier verdicts; the rows of 8y and 10 are both held to what the layout check reads). The kept verdicts on ledges and layout are keyed by the pieces' contents, no longer by their place in the journal. `standing_houses` stands at 8y, `places` and `storey_seats` at 7y. Rehearsal on the tip: passed, 34 steps, 4 runs, 452 s beside other work. 32 test modules green.
Not proven before the bake: step 10 on the real runner with real far levels, the seconds of the new steps on the whole map, and the checks of the House kit on a real new land.

## Handoff / resume

Updated: 2026-12-22
Commit: feat/709-earlier-checks-1222 @ 8b32abaac5
Implemented: 3y, 7sy, 7ky, 8y beside 7y and 10; see above
Validation: tests/test_verify_pieces.py, tests/test_bake_recipe.py, rehearsal
Next action: ride in the bake of 2026-12-22 22:00; then read the seconds per stage from its log. 10g waits for the user
Blockers / unverified: none

## Merged behind the bake's cuts, 2026-12-22

The next bake may start about 16:30 instead of 22:00 (the user, through House kit). 8b32abaac5 conflicts with perf/bake-cuts-2200-1222 (land laid once), so feat/709-after-cuts-1222 @ 11f2bcd66d merges both: it lands right after the bake's branch, never 8b32abaac5. The ledges' judging (--ledges, ledges_parity) is gone with the second land pass; 8y also judges the climbs of steep paths. 16 test modules green; a fresh review of the merge runs. Open: merge the bake branch's new tip after bake1300, one rehearsal, PLEASE LAND.

## Step seconds, bake1300 first run, 2026-12-22

7y ran 38 s on the whole map with nothing kept (31 checks, 33 s of processor). It stopped the bake after step 7c, 34 minutes into the bake, before the side pieces, caves, layout and far levels: four reds (11846 west door, 3248 ringed stand, HS.1063, the river of gem.tharbad). The package log showed only the last of the four: land.log keeps the end of a failed step's log.

## The land check runs on step 5 alone, 2026-12-22

Tried on bake1300's kept run: 'bake.tools.verify 5/out --stage=land' (58 s, a store of its own through MUME_BAKE_STORE) gives the same four reds as 7y on the finished land. Missing there are only ledges.json, paint.bin and paint_ways.bin. So a land check right behind step 5 would have stopped this bake about 10 minutes earlier (6e to 7c took 588 s), and a repair can be judged on one step 5 run. An idea for later, not built: with the land laid once (BAKE.102) only 7p, 7v and 7c stand between 5 and the paint checks.

## Step seconds, bake1300 second run, 2026-12-22

7y: 38.9 s, green, 31 checks, none reused. Steps 3y, 7sy, 7ky and 8y come with the next bake.

## Note 2026-12-23

Seconds of the checks in the bake of 2026-12-23 (bake2, step logs 20261223-051624-world, user + system): 7y 36.8 (32 checks, all run), 7sy 5.7 (6), 7ky 3.0 (1), 8y 23.9 (7), 3y 0.7 (its one check reused, not a full time). Together about 70 s. The checks stopped the bake at 7sy on a real fault, and the look-ahead found the red of 8y while the bake stood at 8. The bake passed; the landing has not (three reds of the after-bake tests, none of this ticket). 10g, recommendation of Tests: not now; the after-bake tests already open the release in the game before anything is pushed, and no red of this night was one a bare opening would have found. The user decides.

## Note 2026-12-23

2026-12-23 11:36: on main with bake2 (be9342e04f holds bfa1af6bb8). The new world's height_invariants_smoke is green. The checks 3y, 7y, 7sy, 7ky and 8y ran in this bake; the look-ahead found one more red (8y) in the failed 05:00 run and did not start when a bake was stopped from outside (09:57). Open: 10g (the game opens each release once) waits for the user's word; recommendation: not now.

## Audit against git 2026-12-27

Checked against git: bfa1af6bb8 (feat/709-after-cuts-1222) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Tests role: wrap up and land, who can pick it up again for what is left. Its last stage note was: Gate 36 of 37, the one red is FIX.1527 (needs this bake). Rehearsal passed on 683a23f736. After the bake: seconds of 3y, 7y, 7sy, 7ky, 8y. Small gap: no test covers asked_present returning None when no check ran (bake/verification/checks.py).
