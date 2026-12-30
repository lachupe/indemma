---
id: "FIX.2369"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2369 — Caras Galadhon's green wall gets its turf crest without leaving sides unclosed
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

## Note 2026-12-30

The user, 2026-12-30: align with the original Codex architect before building ('Mark the ticket to align with the original codex architector'; the Codex sessions are back). The wall as read: mume3d-knowledge/readings/lorien-2026-12-24/buildings.md, Build: earth with turf, no stone.

## Note 2026-12-30

Written, not reviewed, not for Bake 2 (the user kept the wall stone in that bake). Branch fix/2369-turf-crest-1230 @ 4ccc3f74db, on b88c3fbfff; it needs bbdafc4e5f, so bring that commit back with it. Cause: city_lawn makes the room's ground FIELD, so own_side gave no closure once the lawn reason was taken away. Real edges step on a copy of the landing tree and store: 30 problems before, 0 after; all 30 sides are closed stone with the earth crest. The check is unchanged. 932 edge and battlement tests pass. Still open: side stage dry run, a review, a picture.
