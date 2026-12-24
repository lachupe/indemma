---
id: "FEAT.768"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "medium"
topic_plan: "docs/plan/combat-track.md"
requests: ["FEAT.757"]
---

# FEAT.768 — Outdoor ramps and ledges get a measured playable area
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

## Scope and evidence, 2026-12-24

From FEAT.757: figures keep to the playable area, but an outdoor room without a record in data/world/play_zones.json uses a 4.0 circle round the stand point and strips to the exits, not the drawn ground. Of 18,539 such land rooms on the ground grid, 461 have ground more than 1.5 off the room's floor inside the circle (the game's own limit), 1,082 more than 1.0. There somebody can still stand off a ramp or ledge. Wanted: a measured zone for those rooms. Needs one bake step reusing bake/play_zones.py and one bake. Not decided: the user was asked on 2026-12-24 whether to wait until he has fought with the battle lines (recommended); build nothing before his word. Evidence: storage/topics/crowd-review-1224/feat-757.md part F, review-757.md finding 1.
