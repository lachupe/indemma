---
id: "FIX.1589"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1589 — Built floors bend like rubber: a hall's or paved road's tiled floor swings up and down in waves between rooms of different height (Moria 96472)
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

## The user's words 2026-12-23

On <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/third/gate96472-top.png: "the \"roads\" and \"halls\" should not twist like this, as this sinus wave like \"road\" with rubber tiles". Outcome: a built floor (hall, paved road indoors, made of slabs or tiles) is flat over its room; the height between two rooms is taken by a straight stair or a straight ramp with clear edges at the side, never by a curve over the whole room. Natural ground (caves, land, trails) keeps its soft shape. FIX.1585 (the slit under the walls) is the same floor seen at the wall.
