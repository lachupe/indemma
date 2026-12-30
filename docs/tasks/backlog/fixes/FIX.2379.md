---
id: "FIX.2379"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"visual": "No black shape stands outside the rock from the capture rooms"}
topic_plan: "self"
fast_check: "named by the worker"
deep_check: "landing gate and pictures"
stage: "in-progress"
branch: "fix/2368-mouth-dark-1230"
worktree: "mume3d-bf-2368"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2368", "branch": "fix/2368-mouth-dark-1230", "started": "2026-12-30T04:29:11Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "da5ea7fc7d2a", "verdict": "land", "check": ["place_envelope_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-180.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2379 — A black hole in the wall over the stair down in the dwarven crafts hall (69 north)
## Goal and scope

Request: Bugfixing, 2026-12-30, on a picture of main (view 2197c, room 69 looking north at hour 13). Left over from FIX.2197.
Beside the left pillar, over the low steps of the way down, a tall ragged black hole reaches from the floor to the ceiling.
Outcome: the wall is closed, or the opening has rock or a passage behind it.

## Acceptance

- From 69 looking north no black hole shows; what stands there agrees with the room's exits and words.
- The cause is named: a missing piece, a cut too large, or a room beyond that is not drawn.
Capture rooms: 69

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

## Independent review 2026-12-30 · da5ea7fc7d2a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: da5ea7fc7d2a
- verdict: land
- check: place_envelope_smoke
- source: storage/topics/bugfixing-1224b/review-independent-180.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
