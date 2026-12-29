---
id: "FIX.1756"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "face_opening_smoke"}
topic_plan: "self"
fast_check: "face_opening_smoke"
deep_check: "face_opening_smoke"
implementers: ["64b7a994-05e7-4325-9ca1-d27dbb25f694", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "fresh Opus subagent", "model": "opus", "day": "2026-12-26", "sha": "ebab3a0c3d5f", "verdict": "hold", "check": ["face_opening_smoke"], "remaining": "11719 E to deathtrap 11720 open on a level side; 7 deathtrap sides unnamed; 83 cave shell open mouths (797 N) unchecked; test does not guard level sides", "source": "<storage>/bugfix-1226/review-1756-ebab3a0c3d.md", "holders": ["indemma-reviewer", "fresh Opus subagent"], "topic": {}, "recorded_by": "64b7a994-05e7-4325-9ca1-d27dbb25f694"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1756 — A doorway underground opens onto nothing: 116587 north and 38534 south show a black gap
## Goal and scope

Request: found while working on FIX.1725 (Bugfixing session, 2026-12-26).
Outcome: behind an open doorway underground there is a passage or rock to see, never a gap.

## Acceptance

- 116587 north and 38534 south show something drawn behind the opening (a way on, or closed dark rock).
- The count of drawn underground doorways with nothing behind them is known and 0, or each one left is named.
- No earth shows in thin lines at the jambs and lintel of 116587 north.

## Validation

A fast test of the count; the two rooms from the eyes, with a strong light and a bright background (nothing drawn shows as the background).

Named checks: face_opening_smoke.

## Decisions and evidence

116587 (130,-229) leads north to 96671 at (129,-228): no room stands on the cell straight north. 38534 leads south to 38078, far off on the map. Before FIX.1725 the surround's earth filled both openings; main shows the same gap with the surround hidden.
The lines at the jambs vanish with the surround hidden: the drawn opening seems slightly wider than the way's record (inferred).
Pictures: storage/rented/results/measure-1725-glare-fix-1225-235410-2896569/pics, measure-1725-glare-main-1225-235754-3008446/pics.

## Independent review 2026-12-26 · 9d9382f58a · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-26
- sha: 9d9382f58a
- verdict: hold
- check: face_opening_smoke
- remaining: Acceptance 2: what stands behind the 254 level-side ways elsewhere is not verified; 116597 west and east cut no hole in the shown copy.
- source: <storage>/bugfix-1226/review-1756-9d9382f58a.md
- holders: indemma-reviewer
- recorded_by: 64b7a994-05e7-4325-9ca1-d27dbb25f694

## Note 2026-12-26

26 Dec, pushed, not closed: fix/1756-doorway-onto-nothing-1226 @ 9d9382f58a (on 1225j). Review HOLD on acceptance 2: 254 level-side ways unverified; 116597 W and E cut no hole in the shown copy. The Fixes trailer at 871a899ff8 must not reach the landing.

## Independent review 2026-12-26 · ebab3a0c3d5f · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: opus
- day: 2026-12-26
- sha: ebab3a0c3d5f
- verdict: hold
- check: face_opening_smoke
- remaining: 11719 E to deathtrap 11720 open on a level side; 7 deathtrap sides unnamed; 83 cave shell open mouths (797 N) unchecked; test does not guard level sides
- source: <storage>/bugfix-1226/review-1756-ebab3a0c3d.md
- holders: indemma-reviewer, fresh Opus subagent
- recorded_by: 64b7a994-05e7-4325-9ca1-d27dbb25f694

## Note 2026-12-26

26 Dec: the '166 shell ends are blind' claim is wrong, 83 are open mouths. A whole-map test of drawn geometry (way_beyond_smoke, red) fails 330 of 705 underground ways without a room across; pictures show open sky through 113256 east and 17294 west and black beyond 37442 north and 797 north (which the test passes). The test is not yet a judge. <storage>/bugfix-1226/1756-findings.md

## Note 2026-12-26

26 Dec: lands as a PART at dcb0c00f18 (branch fix/1756-doorway-part-1226), no Fixes trailer; stays open. Open: 11719 east unchanged in code (dark in the picture) and the other deathtrap ways. These remaining sides and the sky/black ways have their home in FIX.1909. The red test is on fix/1756-way-beyond-test-1226 @ 21d6a2bcc0.

## Note 2026-12-26

26 Dec, fresh Opus review of exactly dcb0c00f18 AS A PART: LAND, nothing made worse found; not a verdict on closing, the HOLD stays. Non-blocking: no test fails if level_step omits a level side; no pictures at this SHA (79982 S dark is gone and unseen since). Report <storage>/bugfix-1226/review-1756-dcb0c00f18.md

## Note 2026-12-26

26 Dec, gate --landing on dcb0c00f18 itself: red only in way_models_walk_smoke and python test_step_folders, both red on the base; run fix-1756-doorway-part-1226-1226-143807-2584006.

## Note 2026-12-26

26 Dec: this ticket's finished part is merged in fix/bugfixing-laptop-1226d @ 14946d5e74810aee0706fcd5e777e9e8ba2e6358, handed to Bake maintenance for the next bake. The ticket stays open for the rest. Its first working branches were deleted after the merge.

## Seen after nb2 (2026-12-27)

Pictures of main afe17b05de in <storage>/bugfix-1226/landed-nb2, looked at by Bugfixing laptop. 116587 N stays dark behind the doorway. Good.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
