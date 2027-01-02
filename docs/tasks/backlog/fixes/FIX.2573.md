---
id: "FIX.2573"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2573 — A prop may stand where an open door leaf now lies: the room's free area does not know the folded leaf's strip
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

## Found by the review of FIX.2437, 2027-01-02

Since FIX.2437 the leaves of ordinary room doors open away from the character and lie folded along the wall. src/shared/rooms/active_area.gd does not keep that strip free of props, so a prop can stand inside an open leaf. No room is known where it shows; found by reading. The repair changes where props are laid, so it wakes bake steps: it goes with a planned bake, never into a running package. Cliff and tree-wall doorways between two frames keep their old swing (not part of this). Source: <storage>/topics/reviews-0102/review-live-six.md, section FIX.2437.
