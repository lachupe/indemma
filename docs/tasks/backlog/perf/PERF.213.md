---
id: "PERF.213"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "rebuilds for a side per walked room at Bree and on the forest walks, needed and not needed, before and after"}
fast_check: "long_frames_smoke"
---

# PERF.213 — Rooms are built again for a changed side while walking: count how many are not needed at the swap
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

## Note 2026-12-23

From the review of FIX.1498 (arch storage topics/bugfixing-1223/review-1498.md; by reading at 30c69bac44). A side is asked only when the build starts (map_window.gd wants_build(), still_wants_side()), not at the swap (replace_view()), so a rebuild whose side has changed back in between still goes through. In run 201155 of long_frames_smoke 7 rooms were rebuilt for a side, 117565 twice; for none is the need shown. First step: count swaps whose side is no longer wanted (no change of behaviour); only if they are many, ask again at the swap and drop the copy. Room building is the largest cost while walking on the laptop. After PERF.212, FIX.1498 and PERF.206, same files.

## Dependency taken from this record's own text, same files (2026-12-25)

Depends on: PERF.206
