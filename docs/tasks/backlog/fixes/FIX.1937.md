---
id: "FIX.1937"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no bank stands before a kit wall and no bridge end goes through one, counted over the map"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "picture of 116587 west"
---

# FIX.1937 — Moria 116587 west: the lava room's own bank stands as a dark panel before the wall, and the end of the bridge sticks through it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At 116587 west the kit wall is seen, with no dark bank before it and no bridge end through it.
- Every lava or water room whose bank stands before a kit wall is counted and cured by one rule.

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

## Found

26 Dec with FIX.1754 (probe rays): 116587's own Ground/Lava and Ground/TerrainSurface bank stands 0.7 m before the kit wall (dark panel); the orange strip is the end of MapRoom_96671/Props/bridge_cross. Picture: storage/topics/bugfixing-1224b/seen-1754/before-after.jpg, bottom row. Next: count the lava and water rooms whose bank stands before a kit wall.
