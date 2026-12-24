---
id: "FEAT.763"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "large"
requests: ["MAPEDIT.1527"]
---

# FEAT.763 — Ground inside a town can slope as a hillside: Rivendell's vineyard lane rises above the great house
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

## Goal and acceptance 2026-12-24

Request: "I like the idea of raising that ground. Please try to slope it. Try to find a solution for this." (the user, 2026-12-24). No steps in the lane. Outcome: a town may state a `hillside` (points x, y, height; the rooms that stand on it). Its outdoor rooms, the land round them, their fences and rails, the home doors and the drawn storeys read that one height. First user: the vineyard lane of Rivendell. Acceptance: (1) two rooms on the hillside have one height along their shared line, no step and no trough; (2) no path over 17 percent; (3) the bank is planted slope, no open face over 30 degrees outside home plots; (4) a town without a hillside is byte for byte as before, Bree and Moria by name; (5) on the lane every storey of the house is drawn; (6) a walker finds the floor from end to end of the long climbs; (7) the three ways 105212-105219, 115621-105227-105225, 8020-101335 meet where their floors meet.
