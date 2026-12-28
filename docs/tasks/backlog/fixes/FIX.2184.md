---
id: "FIX.2184"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "no daylight along the wall tops of 2482 east"}
topic_plan: "self"
fast_check: "room_skirt_runs_smoke"
deep_check: "landing gate"
---

# FIX.2184 — Slivers of daylight show along the top of the wall once the hidden way is found (2482 east)
## Goal and scope

Request: found by the bug fixing session on 2026-12-28 in the closing pictures of FIX.2084; review 111 had named slivers over the neighbouring panels as left; no words of the user.
Outcome: no daylight shows between a room's wall and its ceiling, whether the way in it is found or not.
Pictures: storage/topics/bugfixing-1224b/seen-nb5-closing-zoom.png, top row (found) against the second (unfound).

## Acceptance

- 2482 east shows no daylight over any panel, found and unfound, in pictures.
- The rooms with the same gap are counted over the map and cured by one rule; room_skirt_runs_smoke covers the case, red first.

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
