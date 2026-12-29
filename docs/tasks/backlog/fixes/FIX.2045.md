---
id: "FIX.2045"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1a41f7cba6", "verdict": "land", "check": ["arrival_spots_smoke"], "remaining": "Next bake (8t); then one dry count over the map of bodies the last fallback still leaves inside a stair.", "source": "storage/topics/bugfixing-1224b/review-independent-90.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c"
worktree: "mume3d-bf-1787"
stage_note: "trial bake and gate passed on the same tree; bake 13:00"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1787", "branch": "fix/bugfixing-bake-1229k@e54702266c1d35946b26b29a1982da910069d18c", "started": "2026-12-29T09:00:50Z"}
---

# FIX.2045 — Cave 5614 looking north: large dark blades and loose rock sheets stand in the room
## Goal and scope

Request: seen while closing FIX.1641. Picture: storage/topics/bugfixing-1224b/seen-close-doubt.png, top left (main 049c22b380).

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- From 5614 no dark blade and no loose sheet of rock is seen in any direction.
- The cause is named and like rooms are counted over the map.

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

## Independent review 2026-12-28 · 1a41f7cba6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1a41f7cba6
- verdict: land
- check: arrival_spots_smoke
- remaining: Next bake (8t); then one dry count over the map of bodies the last fallback still leaves inside a stair.
- source: storage/topics/bugfixing-1224b/review-independent-90.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
