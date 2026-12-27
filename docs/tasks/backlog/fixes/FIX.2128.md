---
id: "FIX.2128"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Ten map edits 1227"
verification: {"scenario": "The strip's dividers have the icons' colour and stand clear of the buttons on both sides"}
topic_plan: "self"
fast_check: "hud_lower_right_smoke"
deep_check: "landing gate and a picture"
implementers: ["7c9c9544-631c-59f0-8b4a-404938212f80", "Ten map edits 1227"]
stage: "in-progress"
branch: "fix/icon-separators-1228"
worktree: "mume3d-icon-separators-1228"
assignment: {"session": "7c9c9544-631c-59f0-8b4a-404938212f80", "name": "Ten map edits 1227", "machine": "archalpha", "worktree": "mume3d-icon-separators-1228", "branch": "fix/icon-separators-1228", "started": "2026-12-27T23:50:46Z"}
---

# FIX.2128 — The lines between the lower-right icon groups do not read as separators
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The two lines between the icon groups at the lower right have the icons' colour and clear room on both sides, so three groups are seen at a glance.
- The row keeps its place in the corner and every icon keeps its size.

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
