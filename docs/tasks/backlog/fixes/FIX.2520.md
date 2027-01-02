---
id: "FIX.2520"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "c377d44ab5d6 2027-01-02"
review: {"reviewer": "Opus reviewer, review 419 (independent, read only)", "model": "opus", "day": "2027-01-01", "sha": "c377d44ab5", "verdict": "land", "check": ["test_planes_tiles.py", "test_word_cliffs.py", "entrances_smoke"], "remaining": "the next bake, then the baked check green", "source": "storage/topics/bugfixing-1230/review-392-397.md, Review 419", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "c377d44ab5d6 2027-01-02"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the next bake, then the baked check green; the builder's name, to know the review is independent (ticket_review.py attribute FIX.2520 --session=NAME)"
---

# FIX.2520 — The camp in the Rolling Hills stands with its east front in the slope (117802 east): its walk was lowered, the hill beside it was not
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

Gate of bake0101b, tests/entrances_smoke.gd: at the front of space:camp-in-the-rolling-hills the ground stands 11.96 over a base of 8.48, 3.5 too deep (limit 1.5). The walk in front fell with its room (floor 9.11 to 7.40, land on the walk about 12.8 to 8.9), the slope beside it only about 1.9, so the model's east edge is in the hill. Mend: the land's rule for a front's own ground beside a lowered walk, or the model seated clear of the slope; next land bake. Related: FIX.2049, FIX.1615. Acceptance: entrances_smoke names no door under the land.

## Note 2027-01-01

The user, 1 Jan 2027, asked by Bugfixing "May this version land with the camp's front partly in the hill and the three boulders in the air, both to be mended in the next bake?": "Land". Postponed for bake0101b: entrances_smoke.

## Note 2027-01-01

Where it happens (kept lands of bake0101b): the room's floor is 6.44 in the stamp step, but the surface solve raises a hill of 14 to 15 over the whole room, and a step after the cliffs cuts the floor back out to 7.90. The camp's front so stands in a pit whose east wall is still 12 to 15. Mend: the surface solve must hold the room's own floor and the front's ground; the cut afterwards is only the symptom's repair. Arrays: same folder as FIX.2519.

## Note 2027-01-01

Cause corrected: the surface solve has no hill here (5.0 to 6.7 over the room); the plane tiles and cliffs lay it on the camp's own cell, in the bake before too, where the check passed by luck. Not mended: needs a choice (a place's own cell keeps its level against the walls of the rooms beside it is recommended) and one tile solved from a run's snapshot. Notes: <storage>/topics/bugfixing-1230/o26-surface-floors/NOTES.md

## Independent review 2027-01-01 · c377d44ab5 · Opus reviewer, review 419 (independent, read only)

- reviewer: Opus reviewer, review 419 (independent, read only)
- model: opus
- day: 2027-01-01
- sha: c377d44ab5
- verdict: land
- check: test_planes_tiles.py, test_word_cliffs.py, entrances_smoke
- remaining: the next bake, then the baked check green
- source: storage/topics/bugfixing-1230/review-392-397.md, Review 419
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
