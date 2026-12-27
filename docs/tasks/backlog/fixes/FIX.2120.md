---
id: "FIX.2120"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2120 — A line right after a whole stat leaves an ended effect standing; info can still drop wounds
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

## What the review found

From the review of indemma-libs land/libs-joint-1227b (<storage>/readings/libs-joint-1227/review.md), traced in the code, not seen live. (1) A foreign line directly after a whole stat, with no blank line between, marks the stat incomplete, so an effect that ended silently stays shown until the next clean stat. The automatic combat reads of FEAT.838 make this more common. (2) info has the older form of the gap FIX.2093 closed for stat (CharLines.cpp:735): a line inside its effects list can still drop tracked wounds. Done when a library test holds both cases. FIX.2093 has no own test for a fight line, a disconnect or a listed wound; add them with it.
