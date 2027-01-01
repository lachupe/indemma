---
id: "FIX.2502"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "1 (Close the 3 already-landed P1s FIX.1964, FIX.1434, FIX.2502)", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2502 — Three cave pictures have no rock version, and two map checks hold rules from before the frost and the hewn walls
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

## Note 2027-01-01

1 Jan 2027, the user, asked 'May I land these four updated checks with the 0.6.3 fixes?' (stream under the Lorien bridge 1.2 and an unmapped way back; hewn walls now built; frost film and camera; dwarven vault, stricter): 'Ok'. Branch fix/release-reds-0101 @ 333e2b5642, no bake. Review 386: LAND once the gate is green; gate PASSED (11 smokes, 12 Python modules), ceilings_smoke green alone.

## Closed by the user, 2027-01-01

> 1 (Close the 3 already-landed P1s FIX.1964, FIX.1434, FIX.2502)

Source: chat 2027-01-01. Recorded by unregistered.
