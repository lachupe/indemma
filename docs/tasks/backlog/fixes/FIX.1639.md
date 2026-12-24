---
id: "FIX.1639"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "a smoke presses a button in a popup window and clicks by screenshot pixel; a play session's ticket upload goes to a dead address"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/inspector_smoke.gd and the play server's Python tests"
deep_check: "the windows play test on the stand-in"
review: {"reviewer": "Opus reviewer subagent", "day": "2026-12-24", "sha": "e37341fe08", "verdict": "land", "check": ["inspector_smoke"], "source": "subagent a570b07424a98bb7b, second report", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
---

# FIX.1639 — Play-test driving: popup dialog buttons invisible to press, click coordinates differ from screenshot pixels, open panels missing from windows, ticket uploads not blocked in test sessions
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Validation

Test only: inspector_smoke (popup_buttons: press and click reach a popup window, windows names open windows once) and tests/test_play_server.py Uploading (a test session's uploads go to a dead address). Found by trying the play server on the stand-in, 2026-12-24.

## Independent review 2026-12-24 · e37341fe08 · Opus reviewer subagent

- reviewer: Opus reviewer subagent
- day: 2026-12-24
- sha: e37341fe08
- verdict: land
- check: inspector_smoke
- source: subagent a570b07424a98bb7b, second report
- recorded_by: 04e012fb-be8c-5c49-bc41-615bb09e7e19
