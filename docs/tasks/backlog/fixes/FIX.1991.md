---
id: "FIX.1991"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Check 101329 and 105212 from both sides, including the upper floor. Distinguish freestanding geometry from wrongly drawn instance interiors. Compare FIX.1741 and the pending archway work."}
topic_plan: "self"
requests: ["a2a70c86f29a523a549182169230838e", "dbccc4e37a0f5221e78cf4b6963bb864", "abf1f3af4d007b0055014609be7a7ddc"]
---

# FIX.1991 — Rivendell shows floating upper boxes and a neighbouring instance on the pine approach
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

## Request link 2026-12-27

## Covers rooms: Path Bordered by Pine Trees (101329) · a2a70c86f29a523a549182169230838e > This house box rendering upstairs - this is problematic. <keep>/finds/request-pictures/a2a70c86f29a523a549182169230838e.webp rooms: Path Bordered by Pine Trees (101329) · dbccc4e37a0f5221e78cf4b6963bb864 > And everything hangs in the air <keep>/finds/request-pictures/dbccc4e37a0f5221e78cf4b6963bb864.webp rooms: Graceful Archway (105212) · abf1f3af4d007b0055014609be7a7ddc > This room to the west is an instance, why does it have a box in the "real" world? <keep>/finds/request-pictures/abf1f3af4d007b0055014609be7a7ddc.webp ## Acceptance Check 101329 and 105212 from both sides, including the upper floor. Distinguish freestanding geometry from wrongly drawn instance interiors. Compare FIX.1741 and the pending archway work.
