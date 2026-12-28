---
id: "FIX.1716"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "After a failed or empty reply the window says what happened and no longer says it is asking."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
landed: "e8d163a5bcd9 2026-12-25"
review: {"reviewer": "Sonnet reviewer subagent", "day": "2026-12-25", "sha": "e8d163a5bc", "verdict": "land", "check": ["trade_windows_smoke"], "source": "subagent ab45cacad43f8a10f", "topic": {}, "recorded_by": "d53a0e84-eb9a-5b04-851b-64f3238971d8", "landed": "e8d163a5bcd9 2026-12-25"}
implementers: ["Sonnet fixer subagent"]
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1716 — Shop and guild windows keep 'Asking the keeper/teacher…' after the request has ended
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

## Independent review 2026-12-25 · e8d163a5bc · Sonnet reviewer subagent

- reviewer: Sonnet reviewer subagent
- day: 2026-12-25
- sha: e8d163a5bc
- verdict: land
- check: trade_windows_smoke
- source: subagent ab45cacad43f8a10f
- recorded_by: d53a0e84-eb9a-5b04-851b-64f3238971d8

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
