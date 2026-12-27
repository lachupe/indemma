---
id: "FIX.2034"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2034 — 116613 north: a hole in the cave rock above the door shows the ceiling of the built room beyond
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

## Seen

2026-12-27 by Bugfixing laptop on main afe17b05de (after the bake nb2), not reported by the user. Picture <storage>/bugfix-1226/landed-nb2/n116613.png: 116613 looking north, the way is open (FIX.1892), but above the door frame a hole as wide as the door, up to the picture's edge, shows the dark masonry ceiling of the built room beyond. At f11535441e (before FIX.1892) the same view was closed rock over a shut door (Bugfixing, 1791-findings.md), so first ask whether FIX.1892's height rule opened too much. Split from FIX.1791. Wanted: closed over the door; the class counted over the whole map; cured at the cause, no room list.
