---
id: "FIX.1742"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "plant_colour_smoke runs to its end and judges the colours"}
topic_plan: "self"
fast_check: "plant_colour_smoke"
deep_check: "landing gate; pictures where a room is named"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "b32136880b8d", "verdict": "land", "check": ["plant_colour_smoke"], "remaining": "none", "source": "storage/topics/bugfixing-1224b/review-independent-1742.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225i@9d3116e874"
worktree: "mume3d-bf-1742"
stage_note: "In the joint branch; with Bake maintenance for landing and bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1742", "branch": "fix/bugfixing-joint-1225i@9d3116e874", "started": "2026-12-26T04:32:32Z"}
---

# FIX.1742 — Red on main: plant_colour_smoke ends in a script error (no 'parts' on a Dictionary), so plant colours are unchecked
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- plant_colour_smoke runs to its end without a script error and judges the plant colours.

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

## Origin, 2026-12-25

Seen by Bugfixing while checking FIX.586; main @ 2c724ad95f fails alone (storage/rented/results/main-1225-144214-2713031): Invalid access to property or key 'parts', about line 183. The run ends after 53 checks. Not taken by Bugfixing.

## Independent review 2026-12-25 · b32136880b8d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b32136880b8d
- verdict: land
- check: plant_colour_smoke
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-1742.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
