---
id: "FIX.1898"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "a roofed room with only an unfound hidden way out is lit as without it"}
topic_plan: "self"
fast_check: "map lighting smoke"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "af8832b89150", "verdict": "land", "check": ["lighting_smoke"], "remaining": "Look at 1763 and 581 after the bake.", "source": "storage/topics/bugfixing-1224b/review-independent-32.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601"
worktree: "mume3d-bf-1782"
stage_note: "joint branch, needs bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1782", "branch": "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601", "started": "2026-12-27T01:36:43Z"}
---

# FIX.1898 — A roofed room's light counts a hidden, unfound way to open sky as a view outside
## Goal and scope

Outcome: MapLighting.sees_outside() counts any exit that leads to open sky. Where the only such exit of a roofed room is hidden and unfound, the room's light tells of it (ADR 0504).
Constraints: the cause is cured where it arises, for every place it affects; no room list, no hand row over a rule.

## Acceptance

- With the hidden way unfound the room is lit as if it were not there; found, as today.
- The rooms affected are counted over the whole map.
- Other light rules that read exits are asked the same question.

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

## Independent review 2026-12-26 · ae629d9e90f0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: ae629d9e90f0
- verdict: land
- check: lighting_smoke
- remaining: lands together with the ticket on roofed rooms' own daylight, so 1763, 581, 9169 and 9714 do not go dark in between
- source: storage/topics/bugfixing-1224b/review-independent-1898.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · af8832b89150 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: af8832b89150
- verdict: land
- check: lighting_smoke
- remaining: Look at 1763 and 581 after the bake.
- source: storage/topics/bugfixing-1224b/review-independent-32.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
