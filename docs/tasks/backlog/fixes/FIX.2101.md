---
id: "FIX.2101"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "tests/test_way_stands.py"
deep_check: "landing gate"
track: "House kit track"
---

# FIX.2101 — Houses the words name are missing until their hidden way is found: 133 building fronts without a reading (1048 s, 2023 s, 3023 n, 4662 w, 9062 n, 9191 w, 9723 n, 10359 n)
## Goal and scope

Request: found with FIX.2036 (storage/topics/bugfixing-1224b/2036-findings.md); a reading job on top of its rows and its rule, after that branch has landed.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Each of the 133 building-like fronts behind a hidden way has a way_stands row: what the room's words say stands that way, with the exact quote, or "nothing named".
- A house the words name stands from the first visit with its door shut (ADR 0504); one they do not name stays away until found; nothing tells where an unnamed way is.
- Pictures of the eight named rooms, unfound.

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
