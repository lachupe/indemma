---
id: "FIX.1717"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A news reply with no posts shows an empty list, never the prompt."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
landed: "331c796a5a8c 2026-12-25"
review: {"reviewer": "Sonnet reviewer subagent", "day": "2026-12-25", "sha": "676802a8ec", "verdict": "land", "check": ["wave4_text_core_smoke"], "source": "subagent ab45cacad43f8a10f", "topic": {}, "recorded_by": "d53a0e84-eb9a-5b04-851b-64f3238971d8", "landed": "331c796a5a8c 2026-12-25"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1717 --session=NAME) \u00b7 planned: scenario \u00b7 A news reply with no posts shows an empty list, never the prompt."
implementers: ["Sonnet fixer subagent"]
---

# FIX.1717 — News window lists MUME's bare prompt as a post when the reply is empty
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

## Independent review 2026-12-25 · 676802a8ec · Sonnet reviewer subagent

- reviewer: Sonnet reviewer subagent
- day: 2026-12-25
- sha: 676802a8ec
- verdict: land
- check: wave4_text_core_smoke
- source: subagent ab45cacad43f8a10f
- recorded_by: d53a0e84-eb9a-5b04-851b-64f3238971d8
