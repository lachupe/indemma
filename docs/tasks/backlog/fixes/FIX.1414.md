---
id: "FIX.1414"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1414 — Bushes and hedges draw bright lime beside near-black trees: the drawn leaves carry a saturated green the room's muting never reaches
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

## Note 2026-12-22

2026-12-22: cause and evidence in <storage>/topics/vegetation-1221/lime-bushes.md. FieldFoliage puts bright greens in vertex colours on a white material (field_foliage.gd:21-24, 103-109); palette.gdshaderinc:414-419 multiplies vertex colour in after the desaturation. On every preset. Direction: one leaf colour on the material, vertex colours only light and dark. Far leaves (24 flat leaves from about 6 m on the laptop) are a second step after FIX.1395 lands. Picture: <storage>/topics/aa706/laptop-mobile/bree-day-10-off.png, room 117063.

## Note 2026-12-22

Capture rooms: 117063
