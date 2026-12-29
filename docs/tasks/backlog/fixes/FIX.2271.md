---
id: "FIX.2271"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test and count"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "f09743ed16e4", "verdict": "land", "check": ["plan_foot_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-153.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458"
worktree: "mume3d-bf-2272"
stage_note: "no bake, reviewed LAND, gate PASSED 17/17 + 12 Python"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2272", "branch": "fix/bugfixing-nobake-1229m@5aad5e52691047bf783fec95475e384e4fa1f458", "started": "2026-12-29T11:48:26Z"}
---

# FIX.2271 — A house's stone foundation stretches up into the wall on a slope, or gets a rock lump under it
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-S1-2); no words of the user.
Outcome: on a slope only the lowest course of a house's foundation goes deeper; courses above the floor keep their height, and a house with its own plinth gets no rock lump.
Depends on: none
Constraints: the cause is cured, not one house; no baked output is edited by hand

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- house-11360, 13880, 5497, 10960, rundown-entryway and inside-the-mindon: no plinth above the floor is stretched.
- house-15120 and the-inner-yard: no rock lump under their own plinth.
- The plans affected are counted over all house plans, before and after.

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

## Cause

Found by House kit partner (HKP-S1-2, storage/topics/house-kit-proofread-1229/findings.md), confirmed by reading: house_kit_crown.gd plan_foot_depth() skips plinth rows that rise above 0.05, but build_portal() puts all plinth rows in one foot node that sink_plan_foot() stretches. Rooms: house-11360, 13880, 5497, 10960, rundown-entryway, inside-the-mindon; rock lump at house-15120 and the-inner-yard. Not seen in the game yet.

## Independent review 2026-12-29 · f09743ed16e4 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: f09743ed16e4
- verdict: land
- check: plan_foot_smoke
- source: storage/topics/bugfixing-1224b/review-independent-153.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

29 Dec: pictures of house-15120 and 11360 before and after are the same. By reading, a house stood on its doorstep (BuildingFront.stand) never calls lay_foot, so the fault and its cure are latent for the plans with a door foot; only a house that fails to stand takes it. Not checked: rundown-entryway, inside-the-mindon, the-inner-yard. The Changelog line of 2aac2b16f7 is withdrawn (coordinator told); the cure stays, proven by house_parts_smoke only.
