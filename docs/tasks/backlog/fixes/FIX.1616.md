---
id: "FIX.1616"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A knowledge change or closing the map during the faces task leaves no stale face and no task running on freed data"}
topic_plan: "self"
fast_check: "unit test of RoomFill's faces task with a held pool"
deep_check: "landing gate"
---

# FIX.1616 — The room fill's faces task reads discovery knowledge while the main loop writes it, and is not waited for at teardown
## Goal and scope

Request: found by the review of FIX.1609 on 2026-12-23, not asked for by the user.
Outcome: RoomFill._start_faces and its task get the same halt and end as the walls' facts batch of FIX.1609.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A knowledge change during the faces task leaves no face drawn from the old knowledge.
- Closing the map waits for the faces task or drops it safely; no task runs on freed data.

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
