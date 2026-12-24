---
id: "FIX.1675"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"visual": "a way down's opening lies inside its plate"}
topic_plan: "self"
fast_check: "a rule test of the front stairs' plate"
deep_check: "bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1675-front-stairs-plates-1224"
worktree: "mume3d-bf-1675"
stage_note: "Sonnet worker solves; the Bugfixing session reviews"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1675", "branch": "fix/1675-front-stairs-plates-1224", "started": "2026-12-24T22:48:37Z"}
---

# FIX.1675 — Front stairs: 299 of 373 ways down with a plate have their opening outside it, because the layout step writes them without fitting a plate
## Goal and scope

Request: found by the review of FIX.1674, 2026-12-24 (storage/topics/bugfixing-1223/review-1674.md); not asked for by the user.
Outcome: a front stairs way down stands with its opening inside its plate, fitted by the same rule as every other way.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The 299 of 373 front-stairs "down" rows whose opening lies outside their plate are counted again after the bake that carries FIX.906 and FIX.1674, then come to 0 or each remaining one is named with its reason.
- 105508, 113746 and 5926 (5.52, 4.97 and 9.26 m outside) are inside; what each moved stair does to its other end is checked.

What is known: bake/layout_rooms/front_stairs.py (step 3l) writes front_stairs.json; no row carries plate_fit, and placed_ways.records() takes the row verbatim. Mostly one-cell rooms. Not yet known: whether the opening shows wrong in the game or only the record does; look at that first.

## Validation

- A rule test of the front stairs' plate, red without the fix; the whole-map count before and after.

Capture rooms: 105508, 113746, 5926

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
