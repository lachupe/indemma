---
id: "FIX.1985"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "The named sides read right in a picture and the same case is counted over the map"}
topic_plan: "self"
fast_check: "a unit test on the rule"
deep_check: "views before and after"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/1754-rest-1226"
worktree: "mume3d-bf-1784"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/1754-rest-1226", "started": "2026-12-27T00:15:05Z"}
---

# FIX.1985 — Rivendell 111187 north: a stone wall stands behind the open double door
## Goal and scope

Request: found by the bug fixing session on 2026-12-27 in the pictures of FIX.1921; no words of the user.
Outcome: an opened door shows the room or the way behind it, never a wall across the opening.

## Acceptance

- 111187 north and 111188 north open onto the next room, in a picture with the doors open.
- The same case is counted over the map and cured by one rule, not by rooms.
- A hidden way keeps its closed side until it is found (ADR 0504).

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
