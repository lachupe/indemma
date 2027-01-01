---
id: "FEAT.944"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Every row that no longer fits the world is refused; beside a whole house every roofed room keeps a wall of its own owner, and every stored house stays byte-identical", "visual": "21422 is seen from the street, inside and above with its holes, and its neighbours stand as before"}
topic_plan: "self"
fast_check: "tests/test_shared_place.py, tests/test_open_roof.py, tests/test_whole_houses.py"
deep_check: "tests/whole_house_smoke.gd, tests/old_kit_smoke.gd and tests/roofless_ceiling_smoke.gd on a shipped world, and views of 21422 from the street, inside and above"
---

# FEAT.944 — Whole houses inside a place they share with others, first the small house 21422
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
