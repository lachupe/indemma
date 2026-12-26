---
id: "BAKE.211"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Less time and fewer bytes per land window with identical plane and surface output"}
topic_plan: "self"
fast_check: "tests/test_planes_tiles.py, tests/test_constraint_pieces.py and tests/test_planes_keep.py for direct, ahead and cold fallback paths"
deep_check: "Compare all tiles, metadata, read dependencies and a local edit against the same input and store. Measure step 5 elapsed and peak memory."
---

# BAKE.211 — Prepare only the surface constraints the planes windows consume in step 5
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
