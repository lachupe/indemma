---
id: "FIX.1946"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1946 — Position sync: wrong terrain or an id the map lacks loses the player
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

## Work 2026-12-26

The user, 2026-12-26: "Improve sync lib. Do not use terrain, when there is enough proof. I mean, do not rely on terrain, to knock out the only of one of the few potential placements. Only apply terrain, if otherwise no data is available. [...] Resync on every possible piece of data?" Branch in indemma-libs: fix/sync-evidence-1226 @ f54951cb7275f2721a983c7463c756f8290d2b32 (no game change, no bake). Acceptance: a followed room stays placed when its terrain differs or MUME's id for it is not on the map; a dim room is placed by its exits' ids. Replay of 625 recorded positions: dim 6 lost before, 0 after; dark 112 lost before, 6 after. Halls and Old Mine with an id the map lacks: all lost before, all tracked after, 0 wrong. ctest 39 of 39. Evidence: <storage>/perf/online-bm-1226/ (bench/, sync-review.md). The protocol spec 12.5 should say a guess may also be one followed room with a contradiction. Still due: independent review, a live walk.

## State 2026-12-27

Not free: built by the session Online game performance; review HOLD on f54951cb72 answered with 6ef3b1c852 (same branch in indemma-libs), not reviewed again, not handed over. Evidence: <storage>/perf/online-bm-1226/review-fix-1946.md. Next: second review, then hand-over.

## Merged with FIX.2063, 2026-12-27

Branch fix/sync-evidence-1226 @ 3e4dc174ee2495e04f7e7acb530bfe093029e0c6 (indemma-libs), pushed, holds main 8076c92. ctest 39 of 39. Replay of the 625 positions: dim 6 lost before, 0 after; dark 112 before, 6 after; no wrong tracked room where every step is reported (dark with unreported steps: 21 before, 23 after). A new number needs a description that agrees (ADR 0473), terrain does not count; away from the step it is a guess. Evidence: <storage>/sync-1946/fix-1946-merge.md on the laptop. Next: second independent review, then hand-over by Live session bugs. Not landed, no live walk.
