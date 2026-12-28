---
id: "FIX.2199"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Read an unread post, switch posts, reopen the reader and compare the list and count with the read state."}
requests: ["53fe5bb58e2701269098b7d98a02f278"]
track: "UX & UI track"
---

# FIX.2199 — Check the Global Reader unread count after displaying News posts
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

## Covers

2026-12-28 · reporter 86c4c606 · Kizdin Crafts (69) · <keep>/finds/request-pictures/53fe5bb58e2701269098b7d98a02f278.webp “it seems news are not marked as read after reading them. could that be?” The Global Reader shows News (7), the Unread filter, post 2803 open and post 2804 still in the list after its text appeared in the log. Check selection versus a server acknowledgement, including refresh. The screenshot alone cannot establish persistence.
