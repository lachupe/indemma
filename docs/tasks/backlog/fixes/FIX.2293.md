---
id: "FIX.2293"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "The recorded wire shows no line of a hidden command"}
topic_plan: "self"
fast_check: "a smoke red before"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/2290-2293-auto-answers-1229"
worktree: "mume3d-bf-1776"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/2290-2293-auto-answers-1229", "started": "2026-12-29T10:58:51Z"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "74b80364ed4b", "verdict": "land", "check": ["quiet_looks_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-154.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.2293 — With hidden auto commands switched off, the level check shows its raw answer (MMXP and numbers), not readable words
## Goal and scope

Request: found 2026-12-29 by the Cockpit tickets session in a stand-in (client main 7faf72b0cd, library bb92635).
Outcome: the player never sees the raw marker line of the level check, whichever way the option stands.
Depends on: none
Constraints: no bake; new parsing belongs in the shared library

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- With the option off the check shows as readable words (level, experience to go) or not at all; never as the raw MMXP line.
- With the option on nothing of it shows.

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

## Independent review 2026-12-29 · 74b80364ed4b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 74b80364ed4b
- verdict: land
- check: quiet_looks_smoke
- source: storage/topics/bugfixing-1224b/review-independent-154.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
