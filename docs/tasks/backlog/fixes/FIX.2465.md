---
id: "FIX.2465"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "The four described tower doors show shut with nothing found, no other way changes"}
topic_plan: "self"
fast_check: "tower ways smoke"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/described-doors-0101"
worktree: "mume3d-bf-1549"
stage_note: "Brief o7-hidden"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1549", "branch": "fix/described-doors-0101", "started": "2026-12-31T21:10:38Z"}
---

# FIX.2465 — A door that a room's own words describe stays behind the tower's body until it is found (4 places)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: a door that a room's own words describe openly is drawn there, shut, from the start; every other unfound way stays hidden as now.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The four counted places show their door as the words say, with nothing found.
- No other unfound way changes: whole-map count before and after.
- A rule test is red before and green after.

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
