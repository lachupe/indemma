---
id: "PERF.219"
kind: "perf"
status: "done"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Check all Bake and PERF tickets, close landed ones,", "day": "2026-12-25", "source": "the user in the Bake maintenance session chat; landed as e3d52531de on main", "recorded_by": "29a42101-26b3-5da6-908d-7615aaec9d97"}
closed: "2026-12-25"
---

# PERF.219 — SidePieces.of() reads a refused side file again on every lookup, 11 MB each time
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

## Note 2026-12-25

Found by the Bake session, 2026-12-25. When the game refuses a side file (an older format than the code expects), SidePieces.of() does not remember the refusal and reads the 11 MB again for every lookup; ceilings_smoke and props_smoke ran over their time by it (FIX.1632). It costs players nothing while game and world match; it makes tests on an older world very slow. Outcome: one read, one refusal, one message.

## Closed by the user, 2026-12-25

> Check all Bake and PERF tickets, close landed ones,

Source: the user in the Bake maintenance session chat; landed as e3d52531de on main. Recorded by 29a42101-26b3-5da6-908d-7615aaec9d97.
