---
id: "FIX.1797"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1797 — 799 single needles of ground over 1 m on the whole map, 101 of them over 2 m: sort the wanted ones from the faults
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

## Decisions and evidence

2026-12-26, from FIX.1770 (storage/topics/bugfixing-1224b/1770-findings.md): on the baked heights 799 points stand more than 1 m above all 8 neighbours (745 open land, 52 beside a cut face, 2 under water; 101 over 2 m; 6 inside a room's core box); 276 pits. Proposed rule: a lone needle is a fault unless it is hand-set, on a crag the words name, or a corner of a cliff face. Count again after the bakes of FIX.1773, 1473 and 1770. Each cause is to be cured at the step that writes it, not by smoothing at the end.

## 111064 belongs here (2026-12-26)

The lone raised point at 7337,2083 (111064 west, from FIX.1770) is one of these. Its tile stage solves a two-column ridge; the join lowers all of it but this row (11.07 among about 9). Which join step spares it needs one planes run with world_bake.py --snapshots; compare the planes.* probes at that column and row. Lone points do not gather on the tile lines (18 columns, 26 rows, 18.7 if even). See storage/topics/bugfixing-1224b/1770-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Sorting and curing needles, including 111064 (from FIX.1694). A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
