---
id: "FIX.2385"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "the flat roofs at 11571 and 3855 show stone, no plain slab"}
worker_size: "small"
topic_plan: "self"
fast_check: "roof smoke and focused Python tests"
deep_check: "stills of 11567 and 17860 beside a slate roof"
---

# FIX.2385 — Flat stone roofs are a bare beige slab without any stone surface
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

Capture rooms: 11567 17860. Built on fix/stone-roof-surface-1230 @ 4273a9e73c (House kit), first review by the lead done, second review running; no bake.

## Note 2026-12-30

Second review: opening one roof cannot open others. After it: the slab edge beside a tower cell closed, test list row added. Known limit, as on kit roofs: no snow and no wet look on this stone. Smokes and pictures running.
