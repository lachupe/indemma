---
id: "BAKE.246"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.246 — A memo that is hit hands on a file its making found missing and a folder it listed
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

## Finding 2026-12-30

Review of BAKE.241. bake/shared/code_ran.py _Memo.__call__: a hit hands on the files its making opened, but not a file the making found missing or a folder it listed. A kept state that saw the memo only as a hit does not notice when that file appears later (bake rules 3.2 and 4.9). Reproduced on made-up memos. No real case today: of the memos the land step reaches, regions.load and mouth_land._frames_bytes read by name files that are in the repository. Wanted: the memo keeps those rows of its making and hands them on, with a test in tests/test_code_ran.py.

## State 2026-12-30

Built in 9a6a7750e3 and reviewed: land. Left: a file missing when the memo was filled that appears later in the same run is recorded as present at the next hit, so an old result can read back; the base had this too, and no real case was found. Smallest fix: keep the stamp of the filling beside each row and record a change where it differs at the hit.
