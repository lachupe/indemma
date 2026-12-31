---
id: "BAKE.247"
kind: "bake"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
implementers: ["ff77d8ed-d1ad-58d4-92e5-1f90847e2494"]
review: {"reviewer": "fresh-reviewer-1230", "model": "Claude Opus", "day": "2026-12-30", "sha": "92a259760f", "verdict": "land", "check": ["test_bake_speedups.py"], "source": "<storage>/bake-improve-1230/review/VERDICT-KEPT.md", "topic": {}, "recorded_by": "ff77d8ed-d1ad-58d4-92e5-1f90847e2494"}
user_word: {"quote": "Close", "day": "2026-12-31", "source": "chat, session Performance tickets; the question was: May I close the bake tickets BAKE.137, BAKE.159, BAKE.224 and BAKE.247?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.247 — A key refuses an array of objects instead of taking its places in memory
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

## Finding 2026-12-30

Review of BAKE.241. bake/shared/surface_resume.py canonical() writes an array as its bytes. For an array of objects these bytes are places in memory, so the key differs in every run and the kept result is never read back, without a word. faf7023c9c and db9b02ebb8 cured one value (the word cliffs' names), not the cause. Wanted: canonical() raises on dtype.hasobject and names the part, after a look at which keys hold such an array today; a test for it.

## Independent review 2026-12-30 · 92a259760f · fresh-reviewer-1230

- reviewer: fresh-reviewer-1230
- model: Claude Opus
- day: 2026-12-30
- sha: 92a259760f
- verdict: land
- check: test_bake_speedups.py
- source: <storage>/bake-improve-1230/review/VERDICT-KEPT.md
- recorded_by: ff77d8ed-d1ad-58d4-92e5-1f90847e2494

## Closed by the user, 2026-12-31

> Close

Source: chat, session Performance tickets; the question was: May I close the bake tickets BAKE.137, BAKE.159, BAKE.224 and BAKE.247?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
