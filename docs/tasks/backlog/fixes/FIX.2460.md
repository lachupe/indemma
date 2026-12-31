---
id: "FIX.2460"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2460 — A house's door shows no leaf after the house is learnt from its street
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

## Note 2026-12-31

Found by the Performance session. On main 2081f0838b gate_unknown_beyond_smoke fails twice, in house_doors_seen_from_the_street: 110582:east|110583:west from the street 110582, the house learnt: leaves per frame [1, 0], and no way hangs the leaves afterwards (got 0, expected 1). So with Discovery on, a door seen from the street loses its leaves the moment its house becomes known. The last run seen passing was on 30 December at 22:26 (branch perf/205-surround-ask-1230). Not yet bisected. Commits on main between them that touch doors: 2d858b2bbe (side door's leaves turn away from the character), 145464c75a (one-stone door), 683837adb7 (a frame repeats less work). perf/317-renew-beside-1231, which rebuilds rooms beside the old ones, fails with the same two lines, so it neither causes nor cures it. Logs: storage/rented/results/probe-gate-main-1231-1231-084433-3772291/tests.
