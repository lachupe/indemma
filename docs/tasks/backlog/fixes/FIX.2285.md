---
id: "FIX.2285"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
closed: "2026-12-30"
superseded_by: "FIX.2271"
---

# FIX.2285 — Framed plain houses get rock under their own stone foot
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

## Source

HKP-S12-2 in storage/topics/house-kit-proofread-1229/findings.md: 51 of 77 plain/*.json plans; same rule as FIX.2271, whose owner (Bugfixing) should cover it. Read, not seen.

## Superseded 2026-12-30 by FIX.2271

Cured by 2aac2b16f7 on main: plan_foot_depth no longer skips a plinth that ends above the floor. Counted on main a4ff71d72f: 76 of 81 plain plans hold a plinth, none gets depth 0, so no rock foot is added. Read and counted, no picture.
