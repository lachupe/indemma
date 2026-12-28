---
id: "FEAT.848"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.848 — The elven shepherdess' cabin (581, 582): one wooden inside to match the log cabin outside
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

## What the words say, and acceptance

Given by the Codex House kit lead (board b1ce3b5bd4dc) for the House kit worker session. Rooms: 580 In Front of a Cabin (outside), 581 Shepherdess' Home and 582 Homely Kitchen (inside, space:shepherdess-home, an instance; an elven shepherdess lives in 581). Words: 580 'the threshold of a lone cabin', 'The green door, inset with a tiny window not much bigger than a peephole, is standing half ajar'. 581 'cosy living room', 'the only window in this room is a big glass window put between two of the ceiling support beams'. 582 'modest room, divided into two parts, kitchen and bedchamber'. Today: outside a log cabin with thatch and a brown door; inside 581 has fine elven stone (elven_house) and 582 plain human stone (mannish). Acceptance: 581 and 582 have the same wooden walls, plank floor and timber roof, both read elven; the cabin's outer door is green with a tiny window, if the outer house kit can say so by data; nothing else changes: not the instance, its way in, positions, the outer model of any other home. The hidden way follows ADR 0504 (580 describes its door openly: drawn, closed until found). Capture rooms: 580 581 582
