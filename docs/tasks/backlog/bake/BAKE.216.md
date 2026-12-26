---
id: "BAKE.216"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Step 7s rebuilds only affected groups on a fit-only code edit and still rebuilds all consumers of a changed shared rule."}
topic_plan: "self"
fast_check: "tests/test_building_fronts.py, tests/test_side_keys.py and tests/test_side_frames.py with a fit-only change and a shared rule change"
deep_check: "Replay the shore fix and compare all side and frame bytes, dependencies, changed views and elapsed time against a full rebuild."
---

# BAKE.216 — Avoid rebuilding every side when only the terrain fit of a building front changes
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
