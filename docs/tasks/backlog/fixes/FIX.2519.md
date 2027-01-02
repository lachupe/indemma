---
id: "FIX.2519"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "83fb39781e65 2027-01-02"
review: {"reviewer": "Opus reviewer, review 419 (independent, read only)", "model": "opus", "day": "2027-01-01", "sha": "c377d44ab5", "verdict": "land", "check": ["test_rim_level.py", "test_mine_slope_boulders.py"], "remaining": "the next bake, then the baked check green", "source": "storage/topics/bugfixing-1230/review-392-397.md, Review 419", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "83fb39781e65 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the next bake, then the baked check green; the builder's name, to know the review is independent (ticket_review.py attribute FIX.2519 --session=NAME)"
---

# FIX.2519 — Three boulders on the rim over the Blue Mountains mine entrance hang in the air (744): the room's north-west corner falls away since bake0101b
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2027-01-01

Gate of bake0101b, tests/python test_no_boulder_hangs_on_the_baked_land: on the new land the ground in the north-west quarter of 744 lies 3 to 5 units lower than before (at the boulder [-6.1,3.3] about 24.4 instead of 27.3), so the boulders at [-6.1,3.3], [-4.5,4.2], [-2.5,4.1] have 2.56, 1.65 and 2.00 of air under their downhill foot (limit 0.3). The three east of the way down stand well (0.05). The room's own floor number is unchanged (27.84) and its core only grew. Mend the land, not the boulders: find the step that cuts the corner away (compare FIX.2516); next land bake. Acceptance: that test green on the baked world, the room's corner at its floor.

## Note 2027-01-01

The user, 1 Jan 2027, asked by Bugfixing "May this version land with the camp's front partly in the hill and the three boulders in the air, both to be mended in the next bake?": "Land". Postponed for bake0101b: test_mine_slope_boulders.

## Note 2027-01-01

Where it happens (kept lands of bake0101b): the stamp step still holds the corner at the room's 27.84; the surface solve after it takes it down to about 24, and no later step changes it. So the surface solve lets a room's own floor corner go: look there, not at the cliffs or the join. Arrays: <storage>/topics/bugfixing-1230/o23-land-two/.

## Note 2027-01-01

Cause corrected: not the surface solve. The bake before held the whole room flat by the pad of the timbered house that MAPEDIT.1833 removed; the hand-rim rule (FIX.1455) did not see closings stated in the layout. Mended on fix/surface-keeps-floors-0101 (83fb39781e), replayed on the kept land, not baked: air under the six boulders at most 0.28. Notes: <storage>/topics/bugfixing-1230/o26-surface-floors/NOTES.md

## Independent review 2027-01-01 · c377d44ab5 · Opus reviewer, review 419 (independent, read only)

- reviewer: Opus reviewer, review 419 (independent, read only)
- model: opus
- day: 2027-01-01
- sha: c377d44ab5
- verdict: land
- check: test_rim_level.py, test_mine_slope_boulders.py
- remaining: the next bake, then the baked check green
- source: storage/topics/bugfixing-1230/review-392-397.md, Review 419
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
