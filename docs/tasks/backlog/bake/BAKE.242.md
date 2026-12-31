---
id: "BAKE.242"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.242 — A side piece's stored list of model sizes depends on what its worker laid before (side_kits.bounds() swallows the read)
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

Found while building BAKE.240, by reading: side_kits.bounds() is a memo that swallows READ.add, so a piece's list depends on the worker's earlier pieces. About 25 side_first pieces showed such a list difference after a recompute. Evidence: storage/bake-improve-1230/w240/FINDINGS.md.

## Note 2026-12-31

The user, 31 December 2026, on this ticket ("A model change can go unnoticed"): "I'd implement this as a warning, max". So a piece whose stored list of model sizes differs never stops a package or bake; the rehearsal says it as a warning, and no bake is run for it.

## Note 2026-12-31

Checked: the warning the user allows at most is there already. Since 48760d0895 (22 December) the preflight only warns when the rehearsal's results differ; only a step that fails stops it. In bake1231b the preflight stopped at 11:35 for the bake checks frame_water and bridge_water and two Python tests, not for this difference. So nothing is to be built for the warning. The cause (side_kits.bounds() is a memo, a hit skips READ.add) stays open at P3: mend it only when step 7s is changed anyway, never with a bake of its own.
