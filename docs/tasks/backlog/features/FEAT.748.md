---
id: "FEAT.748"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.748 — Rivendell's houses wear one look: doorways, corners, leaves, pillars and pavilion roofs match the new walls and slates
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

## Request and findings 2026-12-24

The user on three Rivendell pictures: "There are old broken roofs seen in the background. The walls are mixed from new and old models. And the old ones are smeary, not sure why. They are either very low poly, or the images were bad." and "So, i like the idea, but the mixture of different models makes it look inconsistent". Measured: the pictures show the world of the last bake with the old wall model (elven_house/wall: 62 percent of its front leans 1 to 20 degrees, big uneven triangles) and the old roof models; the new bays and repaired pavilion roofs are in feat/house-kit-all-1223 and come with the next bake. Still old in kit rivendell_house after it: corner, gate-open, door-leaf, the pillar parts; and the pavilion roofs' beige tile beside the new silver-grey slates.
