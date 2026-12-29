---
id: "FIX.1933"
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

# FIX.1933 — Buildings whose door is painted on or modelled half open look the same shut and open: give the models a real leaf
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

## What is seen

Split from FIX.1894 (two-frame model ways without a listed leaf, data/model_doors.json). Static door, same shut and open: 10 buildings. Painted or half-open door that looks open when shut: 7642 1358 112849 11446 1191 17903. Pictures shut/open: storage/topics/bugfixing-1224b/t1894/. The final room and model list comes from FIX.1894's worker in storage/topics/bugfixing-1224b/1782-findings.md; 118836 is being rechecked. Model work, not a client fix; look for an existing model with a real leaf first.

## Count

26 Dec, from FIX.1894: 52 outer faces of shutting ways whose model has no leaf: towers 15, houses and huts 18, rock mouths 4, hollow trees 3, temple 2, other 5, no model named 5. List with models in storage/topics/bugfixing-1224b/1782-findings.md. Until then these look the same shut and open. tools/model_doors.py measure() is where 'this face has no leaf' would be measured.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 52 outer faces of shutting ways without a leaf.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
